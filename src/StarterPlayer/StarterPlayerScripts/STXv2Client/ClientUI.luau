--!nonstrict
-- Steal The XMas v2 – client UI: HUD, banners, action buttons, navigation, panels, toasts, popups.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("STXv2")
local Data = require(Shared:WaitForChild("Data"))
local Format = require(Shared:WaitForChild("Format"))
local Lang = require(Shared:WaitForChild("Lang"))
local Config = Data.Config

local player = Players.LocalPlayer
local UI = {}

-- Theme ------------------------------------------------------------------------------------------
local function hex(h: string)
	return Color3.fromHex(h)
end
local C = {
	Bg = hex(Config.UI.Colors.Background),
	Panel = hex(Config.UI.Colors.Panel),
	Text = hex(Config.UI.Colors.Text),
	Muted = Color3.fromRGB(160, 190, 215),
	Primary = hex(Config.UI.Colors.Primary),
	Danger = hex(Config.UI.Colors.Danger),
	Accent = hex(Config.UI.Colors.Accent),
	Focus = hex(Config.UI.Colors.Focus),
	Ice = Color3.fromRGB(100, 207, 239),
	Lilac = Color3.fromRGB(180, 155, 242),
	Card = Color3.fromRGB(64, 130, 235),
	Gold = Color3.fromRGB(255, 210, 60),
}
-- Roblox-szimulátor stílus: élénk kék panelek, sötét vastag keret
C.Bg = Color3.fromRGB(46, 108, 214)
C.Panel = Color3.fromRGB(46, 108, 214)
C.Muted = Color3.fromRGB(225, 238, 255)
C.Primary = Color3.fromRGB(70, 205, 90)
C.Danger = Color3.fromRGB(240, 70, 80)
C.Ice = Color3.fromRGB(80, 200, 255)
C.Lilac = Color3.fromRGB(175, 110, 255)
local OUTLINE = Color3.fromRGB(16, 28, 62)
UI.Colors = C
local HEAD = Enum.Font.FredokaOne
local BODY = Enum.Font.FredokaOne
local BODY2 = Enum.Font.GothamBold
local FREDOKA = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
UI.FREDOKA = FREDOKA

local function new(class: string, props, children)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do
		if k == "Font" and v == Enum.Font.FredokaOne then
			-- FredokaOne nem ismeri az ő/ű és a cirill betűket: Montserrat ExtraBold (a klienssel jön, teljes betűkészlet)
			o.FontFace = FREDOKA
		elseif k ~= "Parent" then
			o[k] = v
		end
	end
	for _, ch in ipairs(children or {}) do
		ch.Parent = o
	end
	if props and props.Parent then
		o.Parent = props.Parent
	end
	return o
end
UI.new = new

local function corner(r)
	return new("UICorner", { CornerRadius = UDim.new(0, r or 12) })
end
local function stroke(color, th, tr)
	return new("UIStroke", { Color = color or Color3.new(0, 0, 0), Thickness = th or 2, Transparency = tr or 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function pad(px)
	return new("UIPadding", { PaddingLeft = UDim.new(0, px), PaddingRight = UDim.new(0, px), PaddingTop = UDim.new(0, px), PaddingBottom = UDim.new(0, px) })
end

local function label(props)
	local l = new("TextLabel", {
		BackgroundTransparency = 1,
		Font = props.Font or BODY,
		TextColor3 = props.Color or C.Text,
		TextScaled = props.Scaled ~= false,
		TextSize = props.TextSize or 18,
		Text = props.Text or "",
		TextXAlignment = props.AlignX or Enum.TextXAlignment.Left,
		TextYAlignment = props.AlignY or Enum.TextYAlignment.Center,
		Size = props.Size or UDim2.new(1, 0, 0, 24),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.Anchor or props.AnchorPoint or Vector2.zero,
		TextWrapped = true,
		RichText = props.Rich or false,
		ZIndex = props.Z or 1,
		Name = props.Name or "Label",
		LayoutOrder = props.Order or 0,
		Parent = props.Parent,
	})
	if props.Stroke then
		new("UIStroke", { Thickness = props.StrokeTh or 2, Transparency = 0, Color = OUTLINE, LineJoinMode = Enum.LineJoinMode.Round, Parent = l })
	end
	if props.MaxText then
		new("UITextSizeConstraint", { MaxTextSize = props.MaxText, MinTextSize = 10, Parent = l })
	end
	return l
end
UI.Label = label

local function button(props)
	local b = new("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = props.Color or C.Primary,
		Size = props.Size or UDim2.fromOffset(140, 48),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.Anchor or props.AnchorPoint or Vector2.zero,
		Text = "",
		Name = props.Name or "Button",
		LayoutOrder = props.Order or 0,
		ZIndex = props.Z or 1,
		Parent = props.Parent,
	}, { corner(props.Radius or 14), stroke(OUTLINE, 3, 0) })
	-- fényes, "gömbölyű" hatás: felül világos, alul sötétebb
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(235, 235, 235)),
			ColorSequenceKeypoint.new(0.51, Color3.fromRGB(200, 200, 200)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(165, 165, 165)),
		}),
		Rotation = 90,
		Parent = b,
	})
	local l = label({ Parent = b, Text = props.Text or "", Font = props.Font or HEAD, Size = UDim2.new(1, -12, 1, -10), Position = UDim2.fromOffset(6, 4), AlignX = Enum.TextXAlignment.Center, Stroke = true, MaxText = props.MaxText or 26, Z = (props.Z or 1) + 1 })
	l.Name = "Caption"
	local sc = new("UIScale", { Parent = b })
	b.MouseEnter:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.12), { Scale = 1.06 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.06), { Scale = 0.9 }):Play()
	end)
	b.Activated:Connect(function()
		sc.Scale = 0.9
		TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		if props.OnClick then
			UI.Click()
			props.OnClick()
		end
	end)
	return b, l
end
UI.Button = button

-- Ikonok: DevJoob "Simulator Icon Pack" (ingyenes Creator Store, asset 99176447965360) – lásd design/MODEL_REGISTRY.md
local ICON = {
	Speed = "rbxassetid://17368052918",
	Cash = "rbxassetid://15402858705",
	Shop = "rbxassetid://17368217589",
	Index = "rbxassetid://127110909372919",
	Rebirth = "rbxassetid://17368214873",
	Egg = "rbxthumb://type=Asset&id=15482854590&w=150&h=150", -- "green ornament" (Indexitary, ingyenes decal) – gömbdísz
	Gem = "rbxassetid://17368064384",
	Wheel = "rbxassetid://17368197534",
	Gift = "rbxassetid://15402967660",
	Lock = "rbxassetid://17368080973",
	Bonk = "rbxassetid://15403007921",
	Throw = "rbxassetid://15403027709",
	Home = "rbxassetid://15403180857",
	Join = "rbxassetid://17368093079",
	Warning = "rbxassetid://83899021818887",
	SoundOn = "rbxassetid://126420099797067",
	SoundOff = "rbxassetid://78540890913606",
}
UI.Icon = ICON

-- kép-ikon (ha az ikon rbxassetid), különben szöveg
local function icon(parent, id, size: UDim2, pos: UDim2, z)
	if type(id) == "string" and id:find("^rbx") then
		return new("ImageLabel", { Parent = parent, Name = "Icon", BackgroundTransparency = 1, Image = id, ScaleType = Enum.ScaleType.Fit, Size = size, Position = pos, ZIndex = z or 2 })
	end
	return label({ Parent = parent, Text = id or "", Font = HEAD, Size = size, Position = pos, AlignX = Enum.TextXAlignment.Center, Z = z or 2 })
end

-- gomb bal oldali ikonnal
local function iconButton(props)
	local b, l = button(props)
	local h = props.Size and props.Size.Y.Offset or 48
	local sz = h - 16
	icon(b, props.Icon, UDim2.fromOffset(sz, sz), UDim2.fromOffset(8, 8), (props.Z or 1) + 2)
	l.Position = UDim2.fromOffset(sz + 12, 4)
	l.Size = UDim2.new(1, -(sz + 18), 1, -10)
	return b, l
end

local function panel(props)
	local f = new("Frame", {
		BackgroundColor3 = props.Color or C.Panel,
		BackgroundTransparency = props.Transparency or 0.08,
		Size = props.Size,
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.Anchor or props.AnchorPoint or Vector2.zero,
		Name = props.Name or "Panel",
		LayoutOrder = props.Order or 0,
		Visible = props.Visible ~= false,
		ZIndex = props.Z or 1,
		Parent = props.Parent,
	}, { corner(props.Radius or 16), stroke(props.StrokeColor or OUTLINE, props.StrokeTh or 3, 0) })
	new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 205, 215)), Rotation = 90, Parent = f })
	return f
end
UI.Panel = panel

-- Sounds ---------------------------------------------------------------------------------------------
-- hangeffektek közös csoportja (a beállításokban állítható)
local sfxGroup = Instance.new("SoundGroup")
sfxGroup.Name = "STXSfx"
sfxGroup.Volume = 1
sfxGroup.Parent = game:GetService("SoundService")
local sounds = {}
local function sound(id: string, vol: number?)
	local s = new("Sound", { SoundId = id, Volume = vol or 0.5, SoundGroup = sfxGroup, Parent = game:GetService("SoundService") })
	return s
end
-- gombnyomásra nincs hang (a teszterek szerint a pittyenés zavaró)
function UI.Click() end
-- begyűjtés / fejlesztés: halk, lágy csilingelés (Pro Sound Effects, Roblox-licenc) a régi sípolás helyett
local SOFT_CHIME = "rbxassetid://9116163448"
local VOL = { Good = 0.18, Cash = 0.14 }
function UI.PlaySound(name: string)
	local map = {
		Good = SOFT_CHIME,
		Cash = SOFT_CHIME,
		Bad = "rbxasset://sounds/uuhhh.mp3",
		Hit = "rbxasset://sounds/swordlunge.wav",
		Level = "rbxasset://sounds/victory.wav",
		Boom = "rbxasset://sounds/collide.wav",
	}
	local id = map[name]
	if not id then
		return
	end
	sounds[name] = sounds[name] or sound(id, VOL[name] or 0.5)
	sounds[name]:Play()
end

-- Háttérzene: halk, karácsonyi lejátszási lista (DistroKid Official, ingyenes Roblox-licences zenék), menüből némítható
local MUSIC = {
	"rbxassetid://82111562353311", -- Deck the Halls (Festive Lo-Fi Chillout)
	"rbxassetid://107334581245934", -- Jingle Bells (Cozy Holiday Downtempo)
	"rbxassetid://119871365837884", -- Silent Night (Dreamy Christmas Ambient)
	"rbxassetid://114993170766267", -- Winter Sparrow Koto Ambient
	"rbxassetid://71028744392143", -- Joy to the World (Uplifting Organic Chillout)
}
local MUSIC_MAX = 0.36 -- 100%-os zene-hangerő
local musicLevel = 0.6 -- 0..1 (beállítások)
local MUSIC_VOLUME = MUSIC_MAX * musicLevel
local musicOn = true
local music = nil
local function startMusic()
	if music then
		return
	end
	music = new("Sound", { Name = "STXMusic", Volume = MUSIC_VOLUME, Parent = game:GetService("SoundService") })
	task.spawn(function()
		local i = math.random(1, #MUSIC)
		while true do
			music.SoundId = MUSIC[i]
			music.TimePosition = 0
			if musicOn then
				music:Play()
			end
			local t0 = os.clock()
			-- következő szám, ha véget ért (vagy 4 perc után biztonsági léptetés)
			repeat
				task.wait(1)
			until (musicOn and not music.IsPlaying and os.clock() - t0 > 3) or os.clock() - t0 > 240
			i = i % #MUSIC + 1
		end
	end)
end
-- hangerők (0..1) – a beállítások menü és a mentett profil hívja
function UI.SetVolumes(musicV: number?, sfxV: number?)
	if musicV then
		musicLevel = math.clamp(musicV, 0, 1)
		MUSIC_VOLUME = MUSIC_MAX * musicLevel
		if music then
			music.Volume = MUSIC_VOLUME
		end
		UI.SetMusic(musicLevel > 0.001)
	end
	if sfxV then
		sfxGroup.Volume = math.clamp(sfxV, 0, 1)
	end
end

function UI.SetMusic(on: boolean)
	musicOn = on
	startMusic()
	if on then
		if not music.IsPlaying then
			music:Resume()
			if not music.IsPlaying then
				music:Play()
			end
		end
		TweenService:Create(music, TweenInfo.new(1), { Volume = MUSIC_VOLUME }):Play()
	else
		music:Pause()
	end
end

-- Root --------------------------------------------------------------------------------------------------
local gui
local refs = {}
UI.Refs = refs
local state = nil
local send = nil
local modalOpen = nil
local settingsLocal = nil -- { Music, Sfx, Lang } (a beállítások menü és a mentett profil)

local function isSmall()
	local cam = workspace.CurrentCamera
	return cam and cam.ViewportSize.X < Config.UI.MobileBreakpoint
end

-- HUD -----------------------------------------------------------------------------------------------------
-- piros jelvény (számláló / "!") egy gomb jobb felső sarkában
local function badge(parent, text)
	local f = new("Frame", { Parent = parent, Name = "Badge", BackgroundColor3 = Color3.fromRGB(235, 40, 50), Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), ZIndex = 6, Visible = false }, { corner(14), stroke(Color3.new(1, 1, 1), 2.5, 0) })
	local l = label({ Parent = f, Text = text or "!", Font = HEAD, Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3), AlignX = Enum.TextXAlignment.Center, Stroke = true, Z = 7 })
	return f, l
end

-- nagy, körvonalas szám ikonnal (bal alsó sarok, szimulátor-stílus)
local function bigStat(parent, y, ico, color)
	local row = new("Frame", { Parent = parent, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 58), Position = UDim2.fromOffset(0, y) })
	icon(row, ico, UDim2.fromOffset(54, 54), UDim2.fromOffset(0, 2), 2)
	local l = label({ Parent = row, Text = "0", Font = HEAD, Color = color, Size = UDim2.new(1, -62, 1, 0), Position = UDim2.fromOffset(60, 0), Stroke = true, StrokeTh = 3.5, Z = 2 })
	return l, row
end

local function buildHUD()
	local hud = new("Frame", { Parent = gui, Name = "HUD", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(330, 200), Position = UDim2.new(0, 14, 1, -10) })
	refs.Rebirth = label({ Parent = hud, Text = "", Font = BODY, Size = UDim2.fromOffset(140, 22), Position = UDim2.fromOffset(8, 3), Stroke = true, MaxText = 16 })
	-- sebesség + edzési ütem
	refs.Speed = bigStat(hud, 34, ICON.Speed, Color3.fromRGB(205, 130, 255))
	refs.Rate = label({ Parent = hud, Text = "", Font = HEAD, Color = Color3.fromRGB(255, 235, 90), Size = UDim2.fromOffset(150, 24), Position = UDim2.fromOffset(200, 50), AlignX = Enum.TextXAlignment.Left, Stroke = true, Z = 3 })
	-- pénz + jövedelem
	refs.Cash = bigStat(hud, 96, ICON.Cash, Color3.fromRGB(110, 240, 70))
	refs.Income = label({ Parent = hud, Text = "+$0/s", Font = BODY, Color = Color3.fromRGB(210, 255, 190), Size = UDim2.new(1, -62, 0, 22), Position = UDim2.fromOffset(62, 156), Stroke = true, MaxText = 18 })
end

-- Banners (event / boss / rivalry / double cash) --------------------------------------------------------------
local function buildBanners()
	local holder = new("Frame", { Parent = gui, Name = "Banners", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(400, 300) })
	new("UIListLayout", { Parent = holder, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })
	local ev = panel({ Parent = holder, Name = "Event", Size = UDim2.fromOffset(380, 62), Color = Color3.fromRGB(150, 80, 255), Visible = false, Order = 1 })
	refs.EventTitle = label({ Parent = ev, Text = "", Font = HEAD, Color = C.Gold, Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, 4), AlignX = Enum.TextXAlignment.Center, Stroke = true })
	refs.EventBody = label({ Parent = ev, Text = "", Font = BODY2, Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 34), AlignX = Enum.TextXAlignment.Center })
	refs.EventPanel = ev
	local rv = panel({ Parent = holder, Name = "Rival", Size = UDim2.fromOffset(300, 44), Color = Color3.fromRGB(240, 70, 80), Visible = false, Order = 2 })
	refs.RivalText = label({ Parent = rv, Text = "", Font = HEAD, Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), AlignX = Enum.TextXAlignment.Center, Stroke = true })
	refs.RivalPanel = rv
	local dc = panel({ Parent = holder, Name = "Double", Size = UDim2.fromOffset(260, 36), Color = Color3.fromRGB(255, 190, 30), Visible = false, Order = 3 })
	refs.DoubleText = label({ Parent = dc, Text = "", Font = HEAD, Size = UDim2.new(1, -16, 1, -6), Position = UDim2.fromOffset(8, 3), AlignX = Enum.TextXAlignment.Center, Stroke = true })
	refs.DoublePanel = dc
	-- "rebirth-elhető" jelzés felül: csak ha a következő rebirth minden feltétele megvan (kattintásra a Rebirth ablak)
	refs.RebirthReady, refs.RebirthReadyText = iconButton({ Parent = holder, Icon = ICON.Rebirth, Text = "REBIRTH READY!", Color = Color3.fromRGB(255, 150, 40), Size = UDim2.fromOffset(250, 46), Order = 4, MaxText = 24, OnClick = function()
		UI.Open("Rebirth")
	end })
	refs.RebirthReady.Visible = false
	-- boss sáv (felül középen, csak harc / közeledés alatt)
	local bp = panel({ Parent = holder, Name = "Boss", Size = UDim2.fromOffset(360, 84), Color = Color3.fromRGB(170, 35, 55), Visible = false, Order = 0 })
	refs.BossTitle = label({ Parent = bp, Text = "KRAMPUS", Font = HEAD, Color = Color3.fromRGB(255, 220, 120), Size = UDim2.new(0.6, -12, 0, 30), Position = UDim2.fromOffset(12, 6), Stroke = true })
	refs.BossInfo = label({ Parent = bp, Text = "", Font = BODY, Size = UDim2.new(0.6, -12, 0, 20), Position = UDim2.fromOffset(12, 36), Stroke = true })
	local hpBack = new("Frame", { Parent = bp, BackgroundColor3 = Color3.fromRGB(40, 12, 20), Size = UDim2.new(1, -24, 0, 14), Position = UDim2.new(0, 12, 1, -22), Visible = false }, { corner(7), stroke(OUTLINE, 2, 0) })
	refs.BossFill = new("Frame", { Parent = hpBack, BackgroundColor3 = Color3.fromRGB(255, 80, 100), Size = UDim2.fromScale(1, 1) }, { corner(7) })
	refs.BossBar = hpBack
	refs.BossJoin = iconButton({ Parent = bp, Icon = ICON.Join, Text = "Join", Color = C.Primary, Size = UDim2.new(0.4, -12, 0, 44), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), MaxText = 22, OnClick = function()
		send("ArenaEnter")
	end })
	refs.BossPanel = bp
	-- visszaszámláló jobb alul (pl. "KRAMPUS in 4:32")
	refs.Timer = label({ Parent = gui, Name = "Timer", Text = "", Font = HEAD, Color = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -10), Size = UDim2.fromOffset(300, 46), AlignX = Enum.TextXAlignment.Right, Stroke = true, StrokeTh = 3.5 })
end

-- Actions ----------------------------------------------------------------------------------------------------
local function buildActions()
	local holder = new("Frame", { Parent = gui, Name = "Actions", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -64), Size = UDim2.fromOffset(180, 300) })
	new("UIListLayout", { Parent = holder, Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder })
	local keyHint = UserInputService.KeyboardEnabled
	refs.ThrowBtn = iconButton({ Parent = holder, Icon = ICON.Throw, Text = "Throw", Color = C.Ice, Size = UDim2.fromOffset(170, 56), Order = 1, OnClick = function()
		UI.OnThrowButton()
	end })
	refs.LeaveBtn = iconButton({ Parent = holder, Icon = ICON.Home, Text = "Return", Color = Color3.fromRGB(90, 100, 130), Size = UDim2.fromOffset(170, 44), Order = 2, MaxText = 20, OnClick = function()
		send("ArenaLeave")
	end })
	refs.DropBtn = iconButton({ Parent = holder, Icon = ICON.Egg, Text = keyHint and "Drop [G]" or "Drop", Color = Color3.fromRGB(120, 110, 140), Size = UDim2.fromOffset(170, 48), Order = 3, MaxText = 22, OnClick = function()
		send("Drop")
	end })
	refs.LockBtn = iconButton({ Parent = holder, Icon = ICON.Lock, Text = keyHint and "Lock [L]" or "Lock", Color = C.Primary, Size = UDim2.fromOffset(170, 48), Order = 4, MaxText = 22, OnClick = function()
		send("Lock")
	end })
	refs.BonkBtn = iconButton({ Parent = holder, Icon = ICON.Bonk, Text = keyHint and "Bonk [F]" or "Bonk", Color = C.Danger, Size = UDim2.fromOffset(170, 56), Order = 5, OnClick = function()
		send("Bonk")
	end })
	refs.ThrowBtn.Visible = false
	refs.LeaveBtn.Visible = false
	refs.DropBtn.Visible = false
end

-- Fegyver-ikon: ViewportFrame a recept-modellel (hógolyó / dobható: színes gömb) --------------------------------
local RBuild = require(Shared:WaitForChild("RecipeBuilder"))
local function gearView(parent, def, size: UDim2, pos: UDim2, z: number)
	local vp = new("ViewportFrame", { Parent = parent, Name = "Gear", BackgroundTransparency = 1, Size = size, Position = pos, ZIndex = z, Ambient = Color3.fromRGB(200, 200, 210), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -1, -0.5) })
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = vp
	vp.CurrentCamera = cam
	-- Blender-modell (ReplicatedStorage.Models.<Id>, design/weapons_v3), ha van; különben a recept
	local model = def and RBuild.AIModel(def.Id)
	if model then
		-- már kész
	elseif def and def.Parts then
		model = RBuild.Build(def.Parts, def.Id)
	else
		model = Instance.new("Model")
		local col = def and def.Color or { 240, 248, 255 }
		local b = Instance.new("Part")
		b.Shape = Enum.PartType.Ball
		b.Size = Vector3.new(2, 2, 2)
		b.Color = Color3.fromRGB(col[1], col[2], col[3])
		b.Material = Enum.Material.SmoothPlastic
		b.Anchored = true
		b.Parent = model
		if def and def.Slot == "Special" then
			-- dobható: kis masni a tetején
			local bow = Instance.new("Part")
			bow.Size = Vector3.new(1.2, 0.4, 0.4)
			bow.Color = Color3.fromRGB(230, 50, 60)
			bow.Anchored = true
			bow.CFrame = CFrame.new(0, 1, 0)
			bow.Parent = model
		end
	end
	model.Parent = vp
	local cf, sz = model:GetBoundingBox()
	local r = sz.Magnitude * 0.5
	local dist = r / math.tan(math.rad(cam.FieldOfView / 2)) * 0.72
	local dir = Vector3.new(-1, 0.45, -0.7).Unit -- oldalról, kicsit felülről (a cső -Z felé)
	cam.CFrame = CFrame.lookAt(cf.Position - dir * -dist, cf.Position)
	return vp
end
UI.GearView = gearView

-- Hotbar: Bonk / Blaster / Special + Inventory; Tab-bal előhozható, harcban magától látszik ----------------
local hot = { Shown = false, Slots = {} }
local function hotSlot(parent, order: number, key: string, caption: string, color: Color3, onClick)
	local b = new("TextButton", { Parent = parent, Name = "Slot" .. order, Text = "", AutoButtonColor = false, BackgroundColor3 = color, Size = UDim2.fromOffset(86, 86), LayoutOrder = order, ZIndex = 5 }, { corner(16), stroke(OUTLINE, 3, 0) })
	new("UIGradient", { Parent = b, Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)) })
	local k = label({ Parent = b, Text = key, Font = HEAD, Size = UDim2.fromOffset(30, 22), Position = UDim2.fromOffset(4, 2), Stroke = true, Z = 9 })
	k:SetAttribute("NoTranslate", true)
	local cap = label({ Parent = b, Name = "Caption", Text = caption, Font = HEAD, Size = UDim2.new(1, -6, 0, 18), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), AlignX = Enum.TextXAlignment.Center, Stroke = true, Z = 9 })
	local cd = new("Frame", { Parent = b, Name = "Cooldown", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ZIndex = 8 }, { corner(16) })
	local cdText = label({ Parent = b, Name = "CdText", Text = "", Font = HEAD, Size = UDim2.fromScale(1, 0.5), Position = UDim2.fromScale(0, 0.22), AlignX = Enum.TextXAlignment.Center, Stroke = true, Z = 10 })
	cdText:SetAttribute("NoTranslate", true)
	local sc = new("UIScale", { Parent = b })
	b.MouseEnter:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.1), { Scale = 1.07 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.1), { Scale = 1 }):Play()
	end)
	b.Activated:Connect(onClick)
	return { B = b, Cap = cap, Cd = cd, CdText = cdText, Icon = nil, IconId = nil }
end

local function buildHotbar()
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local bar = new("Frame", { Parent = gui, Name = "Hotbar", BackgroundColor3 = Color3.fromRGB(20, 34, 70), BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(4 * 86 + 5 * 10, 106), Visible = false, ZIndex = 4 }, { corner(20), stroke(OUTLINE, 3, 0) })
	new("UIListLayout", { Parent = bar, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })
	hot.Bar = bar
	hot.Slots.Bonk = hotSlot(bar, 1, touch and "" or "F", "Bonk", C.Danger, function()
		send("Bonk")
	end)
	icon(hot.Slots.Bonk.B, ICON.Bonk, UDim2.fromOffset(52, 52), UDim2.fromOffset(17, 10), 7)
	hot.Slots.Blaster = hotSlot(bar, 2, touch and "" or "LMB", "Blaster", C.Ice, function()
		UI.OnThrowButton()
	end)
	hot.Slots.Special = hotSlot(bar, 3, touch and "" or "Q", "Special", Color3.fromRGB(170, 90, 220), function()
		UI.OnSpecialButton()
	end)
	hot.Slots.Bag = hotSlot(bar, 4, touch and "" or "B", "Inventory", C.Gold, function()
		UI.Open("Inventory")
	end)
	icon(hot.Slots.Bag.B, ICON.Gift, UDim2.fromOffset(52, 52), UDim2.fromOffset(17, 10), 7)
	-- töltésjelző a hotbar fölött (töltős fegyvereknél)
	local ch = new("Frame", { Parent = gui, Name = "Charge", BackgroundColor3 = Color3.fromRGB(20, 34, 70), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -126), Size = UDim2.fromOffset(240, 18), Visible = false, ZIndex = 6 }, { corner(9), stroke(OUTLINE, 3, 0) })
	hot.ChargeFill = new("Frame", { Parent = ch, BackgroundColor3 = C.Gold, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = 7 }, { corner(9) })
	hot.Charge = ch
	hot.Touch = touch
	-- érintős eszközön mindig látszik; gépen Tab-bal
	hot.Shown = touch
	-- cooldown-rétegek folyamatos frissítése
	game:GetService("RunService").RenderStepped:Connect(function()
		if not bar.Visible then
			return
		end
		local function cdSet(slot, left: number, total: number)
			if left > 0.05 and total > 0 then
				slot.Cd.Size = UDim2.fromScale(1, math.clamp(left / total, 0, 1))
				slot.CdText.Text = left >= 1 and tostring(math.ceil(left)) or string.format("%.1f", left)
			else
				slot.Cd.Size = UDim2.fromScale(1, 0)
				slot.CdText.Text = ""
			end
		end
		cdSet(hot.Slots.Bonk, math.max(0, (hot.BonkAt or 0) - os.clock()), Config.PvP and Config.PvP.BonkCooldownSeconds or 8)
		if UI.Gear then
			local w, _, sp = UI.Gear()
			cdSet(hot.Slots.Blaster, UI.FireReadyIn and UI.FireReadyIn() or 0, w and w.Cooldown or 1)
			cdSet(hot.Slots.Special, sp and UI.SpecialReadyIn and UI.SpecialReadyIn() or 0, sp and sp.Cooldown or 1)
		end
	end)
end

function UI.SetCharge(k: number?)
	if not hot.Charge then
		return
	end
	hot.Charge.Visible = k ~= nil
	if k then
		hot.ChargeFill.Size = UDim2.fromScale(k, 1)
		hot.ChargeFill.BackgroundColor3 = k >= 1 and C.Primary or C.Gold
	end
end

function UI.ToggleHotbar()
	hot.Shown = not hot.Shown
	UI.UpdateHotbar()
end

-- a snapshot / zónaváltás után: ikonok, feliratok, láthatóság
function UI.UpdateHotbar(s)
	if not hot.Bar then
		return
	end
	s = s or state
	local fighting = player:GetAttribute("InArena") == true or player:GetAttribute("MiniZone") ~= nil
	hot.Bar.Visible = hot.Shown or fighting
	if s and s.BonkIn then
		hot.BonkAt = os.clock() + s.BonkIn
	end
	if not (UI.Gear and s) then
		return
	end
	local w, _, sp = UI.Gear()
	local function setIcon(slot, def)
		local id = def and def.Id or "-"
		if slot.IconId == id then
			return
		end
		if slot.Icon then
			slot.Icon:Destroy()
		end
		slot.IconId = id
		slot.Icon = def and gearView(slot.B, def, UDim2.fromOffset(66, 56), UDim2.fromOffset(10, 6), 7) or nil
	end
	setIcon(hot.Slots.Blaster, w)
	hot.Slots.Blaster.Cap.Text = w and w.Name or "Blaster"
	setIcon(hot.Slots.Special, sp)
	hot.Slots.Special.Cap.Text = sp and sp.Name or "Empty"
end

local stylesTab -- Styles ablak füle (a Shop gomb a Robux fülre nyit)

-- Navigation ---------------------------------------------------------------------------------------------------
-- széles, lekerekített gomb ikonnal (bal oldali menü)
local function wideButton(parent, text, ico, color, order, onClick)
	local b, cap = button({ Parent = parent, Text = text, Color = color, Order = order, Size = UDim2.fromOffset(168, 54), Radius = 14, MaxText = 28, OnClick = onClick })
	cap.TextXAlignment = Enum.TextXAlignment.Left
	cap.Size = UDim2.new(1, -62, 1, -12)
	cap.Position = UDim2.fromOffset(56, 6)
	icon(b, ico, UDim2.fromOffset(44, 44), UDim2.fromOffset(7, 5), 3)
	return b
end

-- négyzetes ikongomb (jobb oldali menü)
local function squareButton(parent, ico, color, order, onClick)
	local b, cap = button({ Parent = parent, Text = "", Color = color, Order = order, Size = UDim2.fromOffset(66, 66), Radius = 16, OnClick = onClick })
	cap.Visible = false
	icon(b, ico, UDim2.new(1, -14, 1, -14), UDim2.fromOffset(7, 7), 3)
	return b
end

local function buildNav()
	local nav = new("Frame", { Parent = gui, Name = "Nav", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.42, 0), Size = UDim2.fromOffset(210, 230) })
	new("UIListLayout", { Parent = nav, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center })
	-- 2026-12-07 HUD: a pénzes boltok (futópad, kunyhó, műhely) a hub standjain vannak; itt csak a Robux-bolt + trailek
	refs.NavShop = wideButton(nav, "Shop", ICON.Gem, Color3.fromRGB(170, 90, 255), 1, function()
		stylesTab = "Robux"
		UI.Open("Styles")
	end)
	refs.NavIndex = wideButton(nav, "Index", ICON.Index, Color3.fromRGB(40, 200, 255), 2, function()
		UI.Open("Index")
	end)
	refs.NavRebirth = wideButton(nav, "Rebirth", ICON.Rebirth, Color3.fromRGB(255, 150, 40), 3, function()
		UI.Open("Rebirth")
	end)
	-- a beállítások gomb alatt kezdődik; a Krampus-gomb (BossSlot) felülre kerül és lejjebb tolja a többit
	local right = new("Frame", { Parent = gui, Name = "NavRight", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 78), Size = UDim2.fromOffset(84, 460) })
	new("UIListLayout", { Parent = right, Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Top, HorizontalAlignment = Enum.HorizontalAlignment.Right })
	refs.NavPen = squareButton(right, ICON.Egg, Color3.fromRGB(240, 60, 60), 1, function()
		UI.Open("Pen")
	end)
	refs.PenBadge, refs.PenBadgeText = badge(refs.NavPen, "0")
	refs.NavWheel = squareButton(right, ICON.Wheel, Color3.fromRGB(255, 165, 30), 3, function()
		UI.Open("Wheel")
	end)
	refs.WheelBadge = badge(refs.NavWheel, "!")
	refs.NavGifts = squareButton(right, ICON.Gift, Color3.fromRGB(50, 195, 110), 4, function()
		UI.Open("Calendar")
	end)
	refs.GiftBadge, refs.GiftBadgeText = badge(refs.NavGifts, "0")
	-- beállítások (jobb felső sarok): hangerő + nyelv
	refs.SettingsBtn = button({ Parent = gui, Name = "SettingsBtn", Text = "", Color = Color3.fromRGB(70, 90, 130), Size = UDim2.fromOffset(52, 52), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 8), Radius = 14, OnClick = function()
		UI.Open("Settings")
	end })
	-- fogaskerék rajzolva (fogak + kör + lyuk)
	local g = new("Frame", { Parent = refs.SettingsBtn, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(34, 34), ZIndex = 3 })
	for k = 0, 3 do
		new("Frame", { Parent = g, BackgroundColor3 = Color3.fromRGB(235, 240, 250), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(8, 34), Rotation = k * 45, ZIndex = 3 }, { corner(2), stroke(OUTLINE, 2, 0) })
	end
	new("Frame", { Parent = g, BackgroundColor3 = Color3.fromRGB(235, 240, 250), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(24, 24), ZIndex = 4 }, { corner(12), stroke(OUTLINE, 2, 0) })
	new("Frame", { Parent = g, BackgroundColor3 = Color3.fromRGB(70, 90, 130), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), ZIndex = 5 }, { corner(5), stroke(OUTLINE, 2, 0) })
	refs.Nav = nav
end

-- Vélemény: kis 💬 gomb a beállítások mellett + küldő ablak --------------------------------------------------
local FEEDBACK_MAX = 300
local function buildFeedback()
	local fb = button({ Parent = gui, Name = "FeedbackBtn", Text = "💬", Color = Color3.fromRGB(70, 90, 130), Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -76, 0, 14), Radius = 12, MaxText = 22 })
	local win = panel({ Parent = gui, Name = "Feedback", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(420, 250), Color = C.Bg, Transparency = 0, StrokeTh = 4, Visible = false, Z = 30 })
	label({ Parent = win, Text = "Send feedback", Font = HEAD, Color = C.Gold, Size = UDim2.new(1, -70, 0, 36), Position = UDim2.fromOffset(16, 10), Stroke = true, Z = 31 })
	local box = new("TextBox", { Parent = win, BackgroundColor3 = Color3.fromRGB(255, 255, 255), TextColor3 = Color3.fromRGB(30, 36, 60), PlaceholderColor3 = Color3.fromRGB(130, 140, 160), Font = BODY2, TextSize = 17, Text = "", MultiLine = true, TextWrapped = true, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, -32, 0, 130), Position = UDim2.fromOffset(16, 54), ZIndex = 31 }, { corner(10), stroke(OUTLINE, 3, 0), pad(8) })
	local count = label({ Parent = win, Text = "0 / " .. FEEDBACK_MAX, Font = BODY2, Color = C.Muted, Size = UDim2.fromOffset(120, 20), Position = UDim2.new(0, 16, 1, -46), Z = 31 })
	count:SetAttribute("NoTranslate", true)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if (utf8.len(box.Text) or 0) > FEEDBACK_MAX then
			box.Text = box.Text:sub(1, utf8.offset(box.Text, FEEDBACK_MAX + 1) - 1)
		end
		count.Text = (utf8.len(box.Text) or 0) .. " / " .. FEEDBACK_MAX
	end)
	local function close()
		win.Visible = false
	end
	button({ Parent = win, Text = "X", Color = C.Danger, Size = UDim2.fromOffset(42, 42), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Z = 32, OnClick = close })
	button({ Parent = win, Text = "Send", Color = C.Primary, Size = UDim2.fromOffset(140, 46), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -10), Z = 32, OnClick = function()
		if #box.Text:gsub("%s", "") < 3 then
			return UI.Toast("Feedback is too short.", "Warn")
		end
		send("Feedback", { Text = box.Text })
		box.Text = ""
		close()
	end })
	local opened = false
	fb.Activated:Connect(function()
		opened = true
		UI.Click()
		box.PlaceholderText = Lang.T("Tell us what you like, what to fix or add!") -- a TextBoxot a Lang nem fordítja
		win.Visible = not win.Visible
	end)
	-- 5 perc játék után néhányszor felvillan, ha még nem nyitotta meg
	task.delay(300, function()
		for _ = 1, 8 do
			if opened or not fb.Parent then
				break
			end
			fb.BackgroundColor3 = C.Gold
			fb.UIScale.Scale = 1.25
			task.wait(0.35)
			fb.BackgroundColor3 = Color3.fromRGB(70, 90, 130)
			fb.UIScale.Scale = 1
			task.wait(0.35)
		end
	end)
end

-- Tutorial / hint bar --------------------------------------------------------------------------------------------
local function buildHint()
	local h = panel({ Parent = gui, Name = "Hint", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(440, 50), Color = Color3.fromRGB(80, 220, 60), Visible = false })
	refs.HintText = label({ Parent = h, Text = "", Font = HEAD, Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), AlignX = Enum.TextXAlignment.Center, Stroke = true })
	refs.Hint = h
	local carry = panel({ Parent = gui, Name = "Carry", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -76), Size = UDim2.fromOffset(380, 44), Color = Color3.fromRGB(255, 150, 40), Visible = false })
	refs.CarryText = label({ Parent = carry, Text = "", Font = HEAD, Size = UDim2.new(1, -20, 1, -8), Position = UDim2.fromOffset(10, 4), AlignX = Enum.TextXAlignment.Center, Stroke = true })
	refs.Carry = carry
end

-- Toasts ---------------------------------------------------------------------------------------------------------
local toastHolder
local function buildToasts()
	toastHolder = new("Frame", { Parent = gui, Name = "Toasts", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.3, 0), Size = UDim2.fromOffset(380, 90) })
	new("UIListLayout", { Parent = toastHolder, Padding = UDim.new(0, 5), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })
	-- kis hírfolyam bal felül: a nem sürgős üzenetek ide kerülnek, az új elem párszor felvillan
	refs.Feed = new("Frame", { Parent = gui, Name = "Feed", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 8), Size = UDim2.fromOffset(280, 70) })
	new("UIListLayout", { Parent = refs.Feed, Padding = UDim.new(0, 5), VerticalAlignment = Enum.VerticalAlignment.Top, SortOrder = Enum.SortOrder.LayoutOrder })
end

local feedOrder = 0
-- gombstílusú kis értesítő; a fontos (nem Info) üzenet aranykeretes villanást kap
local function feed(text: string, color: Color3, important: boolean?)
	feedOrder += 1
	local items = {}
	for _, c in ipairs(refs.Feed:GetChildren()) do
		if c:IsA("Frame") then
			table.insert(items, c)
		end
	end
	if #items >= 2 then -- több nem fér el a +Reward gomb fölött
		table.sort(items, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		items[1]:Destroy()
	end
	local st = stroke(OUTLINE, 3, 0)
	local f = new("Frame", { Parent = refs.Feed, BackgroundColor3 = color, BackgroundTransparency = 0.08, Size = UDim2.fromOffset(280, 32), LayoutOrder = feedOrder }, { corner(10), st })
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(235, 235, 235)),
			ColorSequenceKeypoint.new(0.51, Color3.fromRGB(205, 205, 205)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(175, 175, 175)),
		}),
		Rotation = 90,
		Parent = f,
	})
	local l = label({ Parent = f, Text = text, Font = BODY, Size = UDim2.new(1, -16, 1, -6), Position = UDim2.fromOffset(8, 3), Stroke = true, MaxText = 15 })
	-- becsúszás balról
	local sc = new("UIScale", { Parent = f, Scale = 0.85 })
	TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	if important then
		local shine = new("Frame", { Parent = f, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.35, Size = UDim2.fromScale(1, 1), ZIndex = 3 }, { corner(10) })
		TweenService:Create(shine, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		st.Color = C.Gold
		st.Thickness = 4
		TweenService:Create(st, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 3, true), { Thickness = 2 }):Play()
		task.delay(3, function()
			if st.Parent then
				st.Color, st.Thickness = OUTLINE, 3
			end
		end)
	end
	task.delay(7, function()
		if f.Parent then
			local fade = TweenInfo.new(0.4)
			TweenService:Create(f, fade, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(st, fade, { Transparency = 1 }):Play()
			TweenService:Create(l, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			local ls = l:FindFirstChildOfClass("UIStroke")
			if ls then
				TweenService:Create(ls, fade, { Transparency = 1 }):Play()
			end
			task.wait(0.45)
			f:Destroy()
		end
	end)
end

local toastOrder = 0
local KIND = {
	Info = Color3.fromRGB(46, 108, 214),
	Good = Color3.fromRGB(60, 190, 80),
	Warn = Color3.fromRGB(170, 120, 30),
	Bad = Color3.fromRGB(180, 50, 70),
	Event = Color3.fromRGB(90, 70, 170),
	Boss = Color3.fromRGB(140, 30, 50),
}
-- NPC párbeszéd (segítők): alul középen, lapozható, kis "gépelés" effekttel ---------------------------
local dlg = { Frame = nil, Lines = nil, Index = 1, Anchor = nil }
function UI.DialogClose()
	if dlg.Frame then
		dlg.Frame.Visible = false
	end
	dlg.Lines, dlg.Anchor = nil, nil
end
local function dialogShow()
	local f = dlg.Frame
	local line = dlg.Lines[dlg.Index]
	f.Body.Text = line
	f.Body.MaxVisibleGraphemes = 0
	f.Page.Text = ("%d / %d"):format(dlg.Index, #dlg.Lines)
	f.Next.Caption.Text = dlg.Index < #dlg.Lines and "Next" or "Bye!"
	local my = {}
	dlg.Typing = my
	task.spawn(function()
		local n = utf8.len(f.Body.Text) or #f.Body.Text
		for i = 1, n, 2 do
			if dlg.Typing ~= my then
				return
			end
			f.Body.MaxVisibleGraphemes = i
			task.wait(0.012)
		end
		f.Body.MaxVisibleGraphemes = -1
	end)
end
-- def: { Name, Lines }, anchor: BasePart (ha a játékos elsétál tőle, bezárul)
function UI.Dialog(def, anchor)
	if not gui or not def or not def.Lines or #def.Lines == 0 then
		return
	end
	if not dlg.Frame then
		local f = panel({ Parent = gui, Name = "Dialog", Size = UDim2.fromOffset(560, 150), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -110), Color = Color3.fromRGB(255, 248, 232), Transparency = 0, Z = 40 })
		local tag = panel({ Parent = f, Name = "Tag", Size = UDim2.fromOffset(230, 38), Position = UDim2.fromOffset(18, -22), Color = Color3.fromRGB(205, 45, 55), Transparency = 0, Radius = 12, Z = 42 })
		local nm = label({ Parent = tag, Name = "NameText", Text = "", Font = HEAD, Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), AlignX = Enum.TextXAlignment.Center, Stroke = true, Z = 43 })
		nm.Name = "NameText"
		local body = label({ Parent = f, Text = "", Font = BODY, Color = Color3.fromRGB(50, 36, 30), Size = UDim2.new(1, -40, 1, -72), Position = UDim2.fromOffset(20, 24), Scaled = false, TextSize = 21, AlignY = Enum.TextYAlignment.Top, Z = 41 })
		body.Name = "Body"
		local pg = label({ Parent = f, Text = "", Font = BODY2, Color = Color3.fromRGB(140, 120, 100), Size = UDim2.fromOffset(80, 20), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 20, 1, -14), Z = 41 })
		pg.Name = "Page"
		pg:SetAttribute("NoTranslate", true)
		local nx = button({ Parent = f, Text = "Next", Color = C.Primary, Size = UDim2.fromOffset(130, 42), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -12), Z = 41, OnClick = function()
			if not dlg.Lines then
				return
			end
			if dlg.Index < #dlg.Lines then
				dlg.Index += 1
				dialogShow()
			else
				UI.DialogClose()
			end
		end })
		nx.Name = "Next"
		button({ Parent = f, Text = "X", Color = Color3.fromRGB(220, 60, 60), Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 6), Z = 43, OnClick = UI.DialogClose })
		dlg.Frame = f
		-- elsétálás -> bezár
		task.spawn(function()
			while true do
				task.wait(0.4)
				if dlg.Anchor and f.Visible then
					local ch = player.Character
					local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
					if not hrp or not dlg.Anchor.Parent or (hrp.Position - dlg.Anchor.Position).Magnitude > 18 then
						UI.DialogClose()
					end
				end
			end
		end)
	end
	dlg.Lines, dlg.Index, dlg.Anchor = def.Lines, 1, anchor
	dlg.Frame.Tag.NameText.Text = def.Name or ""
	dlg.Frame.Visible = true
	if isSmall() then
		dlg.Frame.Size = UDim2.fromOffset(360, 150)
	end
	dialogShow()
end

function UI.Toast(text: string, kind: string?, broadcast: boolean?)
	-- középre csak a fontos, saját figyelmeztetés kerül; minden más a kis hírfolyamba
	if broadcast or not (kind == "Warn" or kind == "Bad") then
		feed(text, KIND[kind or "Info"] or KIND.Info, kind ~= nil and kind ~= "Info")
		if kind == "Good" then
			UI.PlaySound("Good")
		end
		return
	end
	toastOrder += 1
	local items = {}
	for _, c in ipairs(toastHolder:GetChildren()) do
		if c:IsA("Frame") then
			table.insert(items, c)
		end
	end
	if #items >= 2 then
		table.sort(items, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		items[1]:Destroy()
	end
	local f = panel({ Parent = toastHolder, Size = UDim2.fromOffset(370, 36), Color = KIND[kind or "Info"] or KIND.Info, Order = toastOrder, Transparency = 0.05 })
	local l = label({ Parent = f, Text = text, Font = BODY, Size = UDim2.new(1, -20, 1, -8), Position = UDim2.fromOffset(10, 4), AlignX = Enum.TextXAlignment.Center, Stroke = true, MaxText = 20 })
	if kind == "Good" then
		UI.PlaySound("Good")
	elseif kind == "Bad" then
		UI.PlaySound("Bad")
	end
	task.delay(Config.UI.ToastSeconds + (#text > 50 and 1.5 or 0), function()
		if f.Parent then
			local st = f:FindFirstChildOfClass("UIStroke")
			TweenService:Create(f, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(l, TweenInfo.new(0.35), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			if st then
				TweenService:Create(st, TweenInfo.new(0.35), { Transparency = 1 }):Play()
			end
			local ls = l:FindFirstChildOfClass("UIStroke")
			if ls then
				TweenService:Create(ls, TweenInfo.new(0.35), { Transparency = 1 }):Play()
			end
			task.wait(0.4)
			f:Destroy()
		end
	end)
end

-- Modal ---------------------------------------------------------------------------------------------------------------
local modal, modalTitle, modalBody, modalTabs
local renderers = {}
local modalSig = nil

local function buildModal()
	local shade = new("TextButton", { Parent = gui, Name = "Shade", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 20 })
	shade.Activated:Connect(function()
		UI.Close()
	end)
	refs.Shade = shade
	modal = panel({ Parent = gui, Name = "Modal", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(680, 520), Visible = false, Z = 21, Color = C.Bg, Transparency = 0, StrokeColor = OUTLINE, StrokeTh = 4 })
	new("UISizeConstraint", { Parent = modal, MaxSize = Vector2.new(680, 560) })
	modalTitle = label({ Parent = modal, Text = "", Font = HEAD, Color = C.Gold, Size = UDim2.new(1, -120, 0, 40), Position = UDim2.fromOffset(18, 10), Stroke = true, Z = 22 })
	button({ Parent = modal, Text = "X", Color = C.Danger, Size = UDim2.fromOffset(48, 48), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Z = 22, OnClick = function()
		UI.Close()
	end })
	modalTabs = new("Frame", { Parent = modal, BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 58), Size = UDim2.new(1, -32, 0, 40), ZIndex = 22 })
	-- fülek: egyforma szélesek, egyenlő közzel, a középső a panel közepén
	new("UIListLayout", { Parent = modalTabs, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })
	modalBody = new("ScrollingFrame", { Parent = modal, BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 104), Size = UDim2.new(1, -32, 1, -116), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 8, ZIndex = 22, BorderSizePixel = 0 })
	refs.Modal = modal
end

local function clearBody()
	for _, c in ipairs(modalBody:GetChildren()) do
		c:Destroy()
	end
	new("UIListLayout", { Parent = modalBody, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
	-- a kártyák körvonala ne vágódjon le a görgethető keret szélén
	new("UIPadding", { Parent = modalBody, PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 6) })
end

local function setTabs(list, active, onPick)
	for _, c in ipairs(modalTabs:GetChildren()) do
		if c:IsA("GuiButton") then
			c:Destroy()
		end
	end
	modalTabs.Visible = list ~= nil
	modalBody.Position = UDim2.fromOffset(16, list and 104 or 60)
	modalBody.Size = UDim2.new(1, -32, 1, list and -116 or -72)
	for i, t in ipairs(list or {}) do
		local b = button({ Parent = modalTabs, Text = t[2], Order = i, Size = UDim2.fromOffset(150, 40), Color = t[1] == active and C.Gold or C.Card, MaxText = 18, Z = 23, OnClick = function()
			onPick(t[1])
		end })
		-- t[3]: átvehető darabszám a fülön -> piros jelvény
		if t[3] and t[3] > 0 then
			local bf, bl = badge(b, tostring(t[3]))
			bf.Visible = true
			bf.ZIndex = 26
			bl.ZIndex = 27
			bf.Size = UDim2.fromOffset(24, 24)
		end
	end
end

-- Generic card row: title, sub, right button
local function card(order, title, sub, btnText, btnColor, onClick, accent)
	local f = panel({ Parent = modalBody, Size = UDim2.new(1, 0, 0, 74), Color = C.Card, Order = order, Z = 23 })
	if accent then
		new("Frame", { Parent = f, BackgroundColor3 = accent, Size = UDim2.new(0, 6, 1, -16), Position = UDim2.fromOffset(8, 8), ZIndex = 24 }, { corner(3) })
	end
	label({ Parent = f, Text = title, Font = HEAD, Color = accent or C.Text, Size = UDim2.new(1, -200, 0, 30), Position = UDim2.fromOffset(22, 8), Z = 24, Stroke = true, MaxText = 24 })
	label({ Parent = f, Text = sub, Font = BODY2, Color = C.Muted, Size = UDim2.new(1, -200, 0, 28), Position = UDim2.fromOffset(22, 38), Z = 24, MaxText = 16, Rich = true })
	if btnText then
		button({ Parent = f, Text = btnText, Color = btnColor or C.Primary, Size = UDim2.fromOffset(160, 50), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), MaxText = 20, Z = 24, OnClick = onClick })
	end
	return f
end
UI.Card = card
local robuxCard
local showOdds -- lent definiálva (a popup-segédek után)

-- Előnézeti kép a kártya bal oldalán (rákattintva nagyít); a szövegek jobbra csúsznak
local ItemPreview = require(script.Parent:WaitForChild("ItemPreview"))
UI.ItemPreview = ItemPreview
local function thumb(f, spec, extraRight: number?)
	local h = f.Size.Y.Offset
	local sz = math.clamp(h - 14, 56, 84)
	for _, l in ipairs(f:GetChildren()) do
		if l:IsA("TextLabel") then
			l.Position = UDim2.fromOffset(l.Position.X.Offset + sz + 6, l.Position.Y.Offset)
			l.Size = UDim2.new(1, l.Size.X.Offset - sz - 6 - (extraRight or 0), 0, l.Size.Y.Offset)
		end
	end
	spec.Title = spec.Title or ""
	return ItemPreview.Thumb(f, spec, UDim2.fromOffset(sz, sz), UDim2.new(0, 18, 0.5, 0), 25, Vector2.new(0, 0.5))
end
UI.Thumb = thumb

-- Egy treadmill-szint modell-receptje
local function treadmillRecipe(i: number)
	local t = Config.Treadmills[i]
	return (t and t.Model and Config.Models[t.Model]) or Config.Models["Treadmill" .. math.clamp(i, 1, 6)]
end

-- Ajándékdoboz a "CLAIM" gomb helyett ------------------------------------------------------------------
-- state: "ready" (kinyitható, ugrál), "locked" (még nem jár, szürkés), "open" (kinyitva, felnyitott fedél)
local bouncers = setmetatable({}, { __mode = "k" })
game:GetService("RunService").RenderStepped:Connect(function()
	local t = os.clock()
	for box, phase in pairs(bouncers) do
		if box.Parent then
			local k = math.abs(math.sin((t + phase) * 4.2))
			box.Position = UDim2.new(0.5, 0, 0, 4 - k * 9)
			box.Rotation = math.sin((t + phase) * 8.4) * 4 * k
		end
	end
end)

local function giftBox(parent, state: string, caption: string, z: number, onClick)
	local holder = new("TextButton", { Parent = parent, Name = "Gift", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromOffset(96, 70), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0), ZIndex = z })
	local box = new("Frame", { Parent = holder, Name = "Box", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(60, 50), ZIndex = z })
	local body = state == "locked" and Color3.fromRGB(120, 132, 165) or Color3.fromRGB(230, 50, 60)
	local lidC = state == "locked" and Color3.fromRGB(140, 152, 185) or Color3.fromRGB(250, 80, 90)
	local rib = state == "locked" and Color3.fromRGB(190, 196, 214) or C.Gold
	-- doboz teste
	local b = new("Frame", { Parent = box, BackgroundColor3 = body, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(50, 32), ZIndex = z + 1 }, { corner(6), stroke(OUTLINE, 2.5, 0) })
	new("Frame", { Parent = b, BackgroundColor3 = rib, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 9, 1, 0), ZIndex = z + 2 })
	if state == "open" then
		-- nyitott doboz: sötét belső, kiszálló csillámok, félrebillent fedél
		new("Frame", { Parent = b, BackgroundColor3 = Color3.fromRGB(90, 20, 30), BorderSizePixel = 0, Position = UDim2.fromOffset(3, 2), Size = UDim2.new(1, -6, 0, 7), ZIndex = z + 3 }, { corner(3) })
		for i, p in ipairs({ { -14, -10 }, { 2, -18 }, { 16, -8 } }) do
			new("Frame", { Parent = box, BackgroundColor3 = i == 2 and Color3.new(1, 1, 1) or C.Gold, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, p[1], 0, 22 + p[2]), Size = UDim2.fromOffset(7, 7), Rotation = 45, ZIndex = z + 4 }, { corner(2) })
		end
	end
	local lid = new("Frame", { Parent = box, BackgroundColor3 = lidC, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(58, 12), ZIndex = z + 5 }, { corner(5), stroke(OUTLINE, 2.5, 0) })
	new("Frame", { Parent = lid, BackgroundColor3 = rib, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 9, 1, 0), ZIndex = z + 6 })
	-- masni a fedél tetején
	for _, s in ipairs({ -1, 1 }) do
		new("Frame", { Parent = lid, BackgroundColor3 = rib, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, s * 7, 0, 3), Size = UDim2.fromOffset(13, 9), Rotation = s * 28, ZIndex = z + 6 }, { corner(5), stroke(OUTLINE, 2, 0) })
	end
	new("Frame", { Parent = lid, BackgroundColor3 = rib, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(7, 7), ZIndex = z + 7 }, { corner(4), stroke(OUTLINE, 2, 0) })
	if state == "open" then
		lid.Position = UDim2.new(0.5, -14, 1, -33)
		lid.Rotation = -26
	end
	label({ Parent = holder, Text = caption, Font = HEAD, Color = state == "ready" and C.Gold or (state == "open" and Color3.fromRGB(200, 255, 200) or C.Muted), Size = UDim2.new(1, 0, 0, 18), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 2), AlignX = Enum.TextXAlignment.Center, Stroke = true, MaxText = 16, Z = z + 8 })
	if state == "ready" then
		bouncers[box] = math.random() * 2
	end
	holder.Activated:Connect(function()
		if state == "ready" and onClick then
			UI.Click()
			bouncers[box] = nil
			-- kinyílás-animáció: a fedél felrepül, utána a szerver frissíti a listát
			TweenService:Create(lid, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, -14, 1, -33), Rotation = -26 }):Play()
			onClick()
		end
	end)
	return holder
end

-- kártya ajándékdobozzal (Playtime / Quests)
local function giftCard(order, title, sub, state, caption, onClick, accent)
	local f = card(order, title, sub, nil, nil, nil, accent)
	f.Size = UDim2.new(1, 0, 0, 80)
	for _, l in ipairs(f:GetChildren()) do
		if l:IsA("TextLabel") then
			l.Size = UDim2.new(1, -140, 0, l.Size.Y.Offset)
		end
	end
	giftBox(f, state, caption, 24, onClick)
	return f
end

local shopTab = "Treadmill"
renderers.Shop = function(s)
	modalTitle.Text = "Shop"
	if shopTab == "Launcher" then
		shopTab = "Treadmill"
	end
	setTabs({ { "Treadmill", "Training" }, { "Base", "Lodge" } }, shopTab, function(t)
		shopTab = t
		modalSig = nil
		UI.Refresh(true)
	end)
	clearBody()
	local nxt = s.Next or {}
	if shopTab == "Treadmill" then
		-- futópad-szintek: sorban vehetők meg, nincsenek biomhoz kötve; mindig a legjobb megvett működik
		local credit = s.LicenseCredit or 0
		local own = s.Licenses or {}
		local act = s.License or 1
		local txt0 = ("Upgrade your treadmill to train faster. Your best level is always used.  Now: +%s Speed/s"):format(string.format("%.2f", s.TrainRate or 0))
		-- a Robux-futópadok szorzója a megvett szintre jön rá (Lv × x1.5 / x2 / x3), a pajta előtti padon is
		local pm = s.PassMult or 1
		txt0 ..= pm > 1 and ("  •  Robux treadmill x%s on top of your level"):format(tostring(pm)) or "  •  Robux treadmills multiply your level (x1.5 / x2 / x3)"
		if credit > 0 then
			txt0 ..= ("  •  Old treadmill credit: $%s"):format(Format.Money(credit))
		end
		local info = label({ Parent = modalBody, Text = txt0, Font = BODY2, Color = C.Focus, Size = UDim2.new(1, 0, 0, 52), Order = 0, Z = 23 })
		info.TextWrapped = true
		info.TextXAlignment = Enum.TextXAlignment.Center
		for i, L in ipairs(Config.TrainingLicenses or {}) do
			local owned = i == 1 or own["B" .. i] == true
			local reached = i <= 2 or own["B" .. (i - 1)] == true -- az előző szint megvan
			local sub = ("%s work/s on pads"):format(Format.Money(L.WorkPerSecond))
			if i == act then
				sub ..= "  <font color='#9FE29F'>(active)</font>"
			elseif not owned and not reached then
				sub ..= "  <font color='#FFB060'>(buy the previous level first)</font>"
			end
			local cost = math.max(0, L.Price - credit)
			local txt, col
			if owned then
				txt, col = (i == act) and "Active" or "Owned", Color3.fromRGB(80, 90, 110)
			elseif not reached then
				txt, col = "Locked", Color3.fromRGB(60, 66, 80)
			else
				txt = cost > 0 and ("$" .. Format.Money(cost)) or "Free (credit)"
				col = s.Cash >= cost and C.Primary or Color3.fromRGB(90, 100, 120)
			end
			local f = card(i, ("Treadmill Lv %d"):format(i), sub, txt, col, function()
				if not owned and reached then
					send("BuyLicense", { Biome = i })
				end
			end, owned and C.Focus or nil)
			thumb(f, { Kind = "Recipe", Recipe = treadmillRecipe(math.clamp(math.ceil(i * 6 / 15), 1, 6)), Title = ("Treadmill Lv %d"):format(i), Sub = sub, Color = owned and C.Focus or nil })
		end
	elseif shopTab == "Base" then
		local o = 0
		local RECIPE = { Slot = "PenSlot", Hatcher = "Hatchery", House = "Base", Lock = "Base" }
		local function row(title, sub, info, cat)
			o += 1
			local f
			if info and info.NeedRebirth then
				f = card(o, title, sub .. ("  <font color='#FFB060'>• needs Rebirth %d</font>"):format(info.NeedRebirth), "Locked", Color3.fromRGB(60, 66, 80), function() end)
			elseif info and info.Biome and (s.Biome or 1) < info.Biome then
				f = card(o, title, sub .. "  <font color='#FFB060'>• needs " .. Config.Biomes[info.Biome].Name .. "</font>", "Locked", Color3.fromRGB(60, 66, 80), function() end)
			elseif info then
				f = card(o, title, sub, "$" .. Format.Money(info.Price), s.Cash >= info.Price and C.Primary or Color3.fromRGB(90, 100, 120), function()
					send("Buy", { Category = cat })
				end)
			else
				f = card(o, title, sub, "MAX", Color3.fromRGB(80, 90, 110), function() end, C.Focus)
			end
			thumb(f, { Kind = "Recipe", Recipe = Config.Models[RECIPE[cat]], Title = title, Sub = sub })
		end
		row("Barn Slot " .. (nxt.Slot and nxt.Slot.Slot or s.Slots), ("You have %d / %d slots. Each rebirth adds +1 for free"):format(s.Slots, Config.Base.MaxSlots), nxt.Slot, "Slot")
		row("Hatcher " .. (nxt.Hatcher and nxt.Hatcher.Hatchers or s.Hatchers), ("Hatch %d / %d ornaments at the same time"):format(s.Hatchers, Config.Base.MaxHatchers), nxt.Hatcher, "Hatcher")
		local house = Config.Base.HouseUpgrades[s.HouseTier]
		row(nxt.House and nxt.House.Name or house.Name, ("Pet income x%s"):format(nxt.House and nxt.House.Mult or house.IncomeMultiplier), nxt.House, "House")
		row("Stronger Lock +5s", ("Lock lasts %ds. Each rebirth adds +5s, and you can buy +5s once per rebirth"):format(s.LockSeconds or 30), nxt.Lock, "Lock")
	end
end

-- Snow Workshop (fegyverbolt) + Inventory (felszerelés) ----------------------------------------------------
local workshopTab = "Weapon"
local invTab = "Weapon"
local GEARLIST = { Weapon = "Weapons", Snowball = "Snowballs", Special = "Specials" }
local function gearStats(def, slot: string): string
	local W = Config.Weapons
	if slot == "Weapon" then
		local dmg = def.Projectiles > 1 and ("%d x%d"):format(def.Damage, def.Projectiles) or tostring(def.Damage)
		local extra = {}
		if def.Splash > 0 then
			table.insert(extra, "splash")
		end
		if def.SlowPercent > 0 then
			table.insert(extra, "slows")
		end
		if def.Pierce > 0 then
			table.insert(extra, "pierce")
		end
		if def.HomingRange > 0 then
			table.insert(extra, "homing")
		end
		if def.Charge > 0 then
			table.insert(extra, "charge")
		end
		if def.Gravity > 0 then
			table.insert(extra, "lob")
		end
		local s = ("%s damage • %s DPS"):format(dmg, Format.Money(math.floor(W.DPS(def) + 0.5)))
		if #extra > 0 then
			s ..= " • " .. table.concat(extra, ", ")
		end
		return s
	elseif slot == "Snowball" then
		return ("x%s damage on every snowball"):format(tostring(def.Mult))
	end
	return ("%d splash damage • %ds recharge"):format(def.Damage, def.Cooldown)
end

-- egy fegyverkártya: ikon + név + leírás/stat + gomb
local function gearCard(order: number, def, slot: string, s, mode: string)
	local G = s.Gear or {}
	local ownedSet = G[GEARLIST[slot]] or {}
	local owned = ownedSet[def.Id] == true
	local equipped = (slot == "Weapon" and G.Weapon == def.Id) or (slot == "Snowball" and G.Snowball == def.Id) or (slot == "Special" and G.Special == def.Id)
	local bName = Config.Biomes[def.RequiredBiome] and Config.Biomes[def.RequiredBiome].Name or "?"
	local bOk = (s.Biome or 1) >= def.RequiredBiome
	local sub = def.Description .. "\n<font color='#A8E8FF'>" .. gearStats(def, slot) .. "</font>"
	if not owned then
		sub ..= ("  <font color='%s'>• %s</font>"):format(bOk and "#9FE29F" or "#FFB060", bName)
	end
	local txt, col
	if owned then
		if equipped then
			txt, col = (slot == "Special") and "Unequip" or "Equipped", (slot == "Special") and Color3.fromRGB(150, 90, 200) or Color3.fromRGB(80, 90, 110)
		else
			txt, col = "Equip", C.Ice
		end
	elseif not bOk then
		txt, col = "Locked", Color3.fromRGB(60, 66, 80)
	else
		txt = def.Price > 0 and ("$" .. Format.Money(def.Price)) or "Free"
		col = s.Cash >= def.Price and C.Primary or Color3.fromRGB(90, 100, 120)
	end
	local f = card(order, def.Name, sub, txt, col, function()
		if owned then
			if not equipped or slot == "Special" then
				send("EquipGear", { Id = def.Id })
			end
		elseif mode == "Shop" and bOk and lOk then
			send("BuyGear", { Id = def.Id })
		end
	end, equipped and C.Gold or (owned and C.Ice or nil))
	f.Size = UDim2.new(1, 0, 0, 92)
	-- ikon a kártya bal oldalán, a szöveg arrébb
	for _, l in ipairs(f:GetChildren()) do
		if l:IsA("TextLabel") then
			l.Position = UDim2.fromOffset(l.Position.X.Offset + 78, l.Position.Y.Offset)
			l.Size = UDim2.new(1, -278, 0, l.Size.Y.Offset)
		end
	end
	for _, l in ipairs(f:GetChildren()) do
		if l:IsA("TextLabel") and l.RichText then
			l.Size = UDim2.new(1, -278, 0, 46)
			l.TextScaled = false
			l.TextSize = 14
			l.TextYAlignment = Enum.TextYAlignment.Top
		end
	end
	ItemPreview.Thumb(f, { Kind = "Gear", Def = def, Title = def.Name, Sub = sub, Color = equipped and C.Gold or (owned and C.Ice or nil) }, UDim2.fromOffset(72, 72), UDim2.new(0, 18, 0.5, 0), 25, Vector2.new(0, 0.5))
	return f
end

local function gearTabs(cur: string, onPick)
	setTabs({ { "Weapon", "Blasters" }, { "Snowball", "Snowballs" }, { "Special", "Specials" } }, cur, onPick)
end

renderers.Workshop = function(s)
	modalTitle.Text = "Snow Workshop"
	gearTabs(workshopTab, function(t)
		workshopTab = t
		modalSig = nil
		UI.Refresh(true)
	end)
	clearBody()
	local tipText = workshopTab == "Weapon" and "Blasters work in the Krampus Arena and at mini-boss platforms." or (workshopTab == "Snowball" and "Permanent recipe. Unlimited snowballs. Only one is active." or "Permanent unlock. Recharges after use. Throw with Q.")
	local tip = label({ Parent = modalBody, Text = tipText, Font = BODY2, Color = C.Focus, Size = UDim2.new(1, 0, 0, 22), Order = 0, Z = 23 })
	tip.TextXAlignment = Enum.TextXAlignment.Center
	for i, def in ipairs(Config.Weapons[GEARLIST[workshopTab]]) do
		gearCard(i, def, workshopTab, s, "Shop")
	end
end

renderers.Inventory = function(s)
	modalTitle.Text = "Inventory"
	gearTabs(invTab, function(t)
		invTab = t
		modalSig = nil
		UI.Refresh(true)
	end)
	clearBody()
	local G = s.Gear or {}
	local ownedSet = G[GEARLIST[invTab]] or {}
	local o = 1
	-- Bonk mindig a tiéd (az első fülön)
	if invTab == "Weapon" then
		local f = card(o, "Bonk", "Your trusty bonk! Knocks ornaments out of thieves' hands. [F]", nil, nil, nil, C.Danger)
		thumb(f, { Kind = "Recipe", Recipe = Config.Models.BonkMitten, Image = ICON.Bonk, Title = "Bonk", Sub = "Your trusty bonk! Knocks ornaments out of thieves' hands. [F]", Color = C.Danger })
		o += 1
	end
	for _, def in ipairs(Config.Weapons[GEARLIST[invTab]]) do
		if ownedSet[def.Id] then
			gearCard(o, def, invTab, s, "Inventory")
			o += 1
		end
	end
	if o <= 2 and invTab ~= "Weapon" or o == 1 then
		local tip = label({ Parent = modalBody, Text = "Nothing here yet. Visit the Snow Workshop in the hub!", Font = BODY2, Color = C.Muted, Size = UDim2.new(1, 0, 0, 24), Order = 99, Z = 23 })
		tip.TextXAlignment = Enum.TextXAlignment.Center
	end
	local tip = label({ Parent = modalBody, Text = "Tab: show / hide hotbar  •  B: inventory  •  Q: throw special", Font = BODY2, Color = C.Muted, Size = UDim2.new(1, 0, 0, 22), Order = 100, Z = 23 })
	tip.TextXAlignment = Enum.TextXAlignment.Center
end

renderers.Pen = function(s)
	modalTitle.Text = ("My Pen  (%d / %d)"):format(#s.Pets + #s.Eggs, s.Slots)
	setTabs(nil)
	clearBody()
	local list = table.clone(s.Pets)
	table.sort(list, function(a, b)
		return a.Income > b.Income
	end)
	local o = 0
	local shielded = 0
	for _, pet in ipairs(list) do
		if (pet.ShieldLeft or 0) > 0 then
			shielded += 1
		end
	end
	if #list > 0 then
		o += 1
		local sl = label({ Parent = modalBody, Text = ("Shielded pets: %d / %d  •  Shield: 30 min for Cash"):format(shielded, s.PetShieldMax or 0), Font = BODY2, Color = Color3.fromRGB(110, 200, 255), Size = UDim2.new(1, 0, 0, 24), Order = o, Z = 23 })
		sl.TextXAlignment = Enum.TextXAlignment.Center
	end
	if #s.Eggs > 0 then
		o += 1
		local bar = new("Frame", { Parent = modalBody, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 54), LayoutOrder = o, ZIndex = 23 })
		new("UIListLayout", { Parent = bar, FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 12) })
		for _, id in ipairs({ "InstantHatch", "HatchAll" }) do
			local e = Data.Product[id]
			if e then
				button({ Parent = bar, Text = ("%s  R$ %d"):format(e.Name, e.SuggestedRobux), Color = Color3.fromRGB(40, 160, 90), Size = UDim2.fromOffset(230, 48), MaxText = 20, Z = 24, OnClick = function()
					send("Product", { Id = id })
				end })
			end
		end
	end
	for _, e in ipairs(s.Eggs) do
		o += 1
		local egg = Data.Egg[e.EggId]
		local status = e.Raided and "Being stolen!" or ("Hatching: " .. Format.Time(e.HatchRemaining))
		local sub = status .. " • Mystery pet inside!"
		local f = card(o, egg.Name, sub, nil, nil, nil, Data.RarityColor(egg.Rarity))
		thumb(f, { Kind = "Egg", Def = egg, Title = egg.Name, Sub = egg.Rarity .. " • " .. sub, Color = Data.RarityColor(egg.Rarity) })
	end
	for _, pet in ipairs(list) do
		o += 1
		local def = Data.Pet[pet.PetId]
		local name = (pet.SizeId ~= "Regular" and (pet.SizeId .. " ") or "") .. (pet.MutationId ~= "Plain" and (pet.MutationId .. " ") or "") .. def.Name
		local sub = ("%s • $%s/s • sells for $%s"):format(def.Rarity, Format.Rate(pet.Income), Format.Money(pet.Sell))
		if pet.Raided then
			sub = "<font color='#FF6060'>Being stolen! Bonk the thief!</font>"
		elseif (pet.ShieldLeft or 0) > 0 then
			sub = ("<font color='#6EC8FF'>Shielded: %s</font> • %s"):format(Format.Time(pet.ShieldLeft), sub)
		end
		-- Pet Shield: 30 perc pénzért (a kártya gombja)
		local safe = table.find(Config.Base.ProtectedSlots, pet.Slot) ~= nil
		local full = (pet.ShieldLeft or 0) <= 0 and shielded >= (s.PetShieldMax or 0)
		local canCash = not full and s.Cash >= (pet.ShieldPrice or math.huge)
		if safe then
			sub = "<font color='#6EC8FF'>Always safe</font> • " .. sub
		end
		local f = card(o, name, sub, not safe and ("Shield $" .. Format.Money(pet.ShieldPrice or 0)) or nil, canCash and Color3.fromRGB(60, 140, 220) or Color3.fromRGB(90, 100, 120), function()
			send("PetShield", { GUID = pet.GUID })
		end, Data.RarityColor(def.Rarity))
		thumb(f, { Kind = "Pet", Def = def, Title = name, Sub = sub, Color = Data.RarityColor(def.Rarity) })
	end
	if #list > 0 then
		o += 1
		local tip = label({ Parent = modalBody, Text = "Visit the Pet Sell Stand in the hub to sell pets.", Font = BODY2, Color = C.Muted, Size = UDim2.new(1, 0, 0, 24), Order = o, Z = 23 })
		tip.TextXAlignment = Enum.TextXAlignment.Center
	end
	if o == 0 then
		label({ Parent = modalBody, Text = "Your pen is empty. Steal an ornament from a nest and bring it home!", Font = BODY, Color = C.Muted, Size = UDim2.new(1, 0, 0, 40), Z = 23 }).TextXAlignment = Enum.TextXAlignment.Center
	end
end

renderers.Index = function(s)
	local have = {}
	for _, id in ipairs(s.Collection) do
		have[id] = true
	end
	-- a heist-fa petek (NoIndex) nem számítanak bele a gyűjteménybe
	local total, got = 0, 0
	for _, pet in ipairs(Config.Pets) do
		if not pet.NoIndex then
			total += 1
			if have[pet.Id] then
				got += 1
			end
		end
	end
	modalTitle.Text = ("Pet Collection  %d / %d"):format(got, total)
	setTabs(nil)
	clearBody()
	local claimed = {}
	for _, b in ipairs(s.IndexClaims or {}) do
		claimed[b] = true
	end
	-- biomonként: fejléc (haladás + jutalom) és a biom petjeinek rácsa
	local byBiome = {}
	for _, pet in ipairs(Config.Pets) do
		if not pet.NoIndex then -- a heist-fa petek (Nagy Fa, Óriásfa) nincsenek a gyűjteményben
			local bi = Config.PetOriginBiome(pet.Id) or 1
			byBiome[bi] = byBiome[bi] or {}
			table.insert(byBiome[bi], pet)
		end
	end
	local order = 0
	for bi, biome in ipairs(Config.Biomes) do
		local pets = byBiome[bi]
		if pets then
			local got = 0
			for _, pet in ipairs(pets) do
				if have[pet.Id] then
					got += 1
				end
			end
			local done = got == #pets
			order += 1
			local sub = claimed[bi] and "Claimed: +5% pet income forever" or ("%d / %d collected • Reward: Giant Aurora ornament + 5%% pet income forever"):format(got, #pets)
			card(order, biome.Name, sub, claimed[bi] and "Claimed" or (done and "CLAIM!" or "Locked"), claimed[bi] and Color3.fromRGB(80, 90, 110) or (done and C.Gold or Color3.fromRGB(60, 66, 80)), function()
				if done and not claimed[bi] then
					send("ClaimIndex", { Biome = bi })
				end
			end, done and C.Gold or nil)
			order += 1
			local grid = new("Frame", { Parent = modalBody, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = 23 })
			new("UIGridLayout", { Parent = grid, CellSize = UDim2.fromOffset(150, 172), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder })
			UI.IndexGrid(grid, pets, have)
		end
	end
end

function UI.IndexGrid(grid, list, have)
	for i, pet in ipairs(list) do
		local known = have[pet.Id]
		local f = panel({ Parent = grid, Size = UDim2.fromOffset(150, 172), Color = known and C.Card or Color3.fromRGB(20, 30, 44), Order = i, Z = 23 })
		-- előnézet: ismert pet színesben, ismeretlen sötét sziluettként
		local tb = ItemPreview.Thumb(f, { Kind = "Pet", Def = pet, Title = known and pet.Name or "???", Sub = known and (pet.Rarity .. " • $" .. Format.Money(pet.IncomePerSecond) .. "/s base") or "Hatch this pet to reveal it!", Color = Data.RarityColor(pet.Rarity), Silhouette = not known }, UDim2.fromOffset(82, 82), UDim2.new(0.5, 0, 0, 6), 25, Vector2.new(0.5, 0))
		label({ Parent = f, Text = known and pet.Name or "???", Font = HEAD, Color = known and Data.RarityColor(pet.Rarity) or C.Muted, Size = UDim2.new(1, -12, 0, 32), Position = UDim2.fromOffset(6, 92), AlignX = Enum.TextXAlignment.Center, Z = 24, Stroke = true, MaxText = 18 })
		label({ Parent = f, Text = pet.Rarity, Font = BODY2, Color = Data.RarityColor(pet.Rarity), Size = UDim2.new(1, -12, 0, 18), Position = UDim2.fromOffset(6, 128), AlignX = Enum.TextXAlignment.Center, Z = 24 })
		label({ Parent = f, Text = "$" .. Format.Money(pet.IncomePerSecond) .. "/s base", Font = BODY2, Color = C.Muted, Size = UDim2.new(1, -12, 0, 16), Position = UDim2.fromOffset(6, 148), AlignX = Enum.TextXAlignment.Center, Z = 24 })
	end
end

local rebirthConfirm = 0 -- kétlépéses megerősítés: az első kattintás után 6 mp-ig élesítve
renderers.Rebirth = function(s)
	modalTitle.Text = "Rebirth"
	setTabs(nil)
	clearBody()
	local R = Config.Rebirth
	label({ Parent = modalBody, Text = ("Rebirths: %d / %d"):format(s.Rebirths, R.Max), Font = HEAD, Color = C.Gold, Size = UDim2.new(1, 0, 0, 34), Z = 23, Order = 1 }).TextXAlignment = Enum.TextXAlignment.Center
	local q = s.RebirthReq
	if s.Rebirths >= R.Max or not q then
		card(3, "Max rebirth reached", "You are a true Christmas legend!", nil)
		return
	end
	-- mi marad / mi nullázódik
	local info = label({ Parent = modalBody, Text = "<font color='#FF9A8A'>Resets:</font> Cash, uncollected Cash, Speed\n<font color='#9FE29F'>Keeps:</font> pets, ornaments, slots, hatchers, treadmills, gear, trails, titles", Font = BODY2, Size = UDim2.new(1, 0, 0, 48), Z = 23, Order = 2 })
	info.RichText = true
	info.TextWrapped = true
	info.TextXAlignment = Enum.TextXAlignment.Center
	local cashOk = q.Have.Cash >= q.Cost
	card(3, "Cash (incl. uncollected)", ("$%s / $%s"):format(Format.Money(q.Have.Cash), Format.Money(q.Cost)), cashOk and "Done" or "Not yet", cashOk and Color3.fromRGB(40, 170, 90) or Color3.fromRGB(90, 100, 120), function() end, cashOk and C.Focus or nil)
	local pet = q.PetId and Data.Pet[q.PetId]
	card(4, ("Give up one %s pet (or rarer)"):format(q.PetRarity), pet and ("Uses: <b>%s</b> (%s). Star a pet to protect it."):format(pet.Name, pet.Rarity) or ("You have no %s pet yet – favorites don't count."):format(q.PetRarity), pet and "Done" or "Not yet", pet and Color3.fromRGB(40, 170, 90) or Color3.fromRGB(90, 100, 120), function() end, pet and Data.RarityColor(pet.Rarity) or nil)
	-- jutalom
	local gains = { ("Income x%s"):format(tostring(q.IncomeMult)), ("Training x%s"):format(tostring(q.TrainingMult)), ("+1 Barn Slot (%d bonus total)"):format(q.SlotBonus or 0) }
	for _, u in ipairs(q.Unlocks or {}) do
		table.insert(gains, "Unlocks " .. u)
	end
	if q.Title then
		table.insert(gains, ('Title "%s"'):format(q.Title))
	end
	card(9, "You gain", table.concat(gains, "  •  "), nil, nil, nil, C.Gold)
	local armed = os.clock() < rebirthConfirm
	local txt = (not q.Ok and "Not yet") or (armed and "CONFIRM!" or "REBIRTH")
	card(10, "Rebirth " .. q.Number, armed and "<font color='#FFD45A'>Click again to confirm. Cash and Speed reset!</font>" or "Ready when you are.", txt, q.Ok and (armed and C.Danger or Color3.fromRGB(200, 120, 40)) or Color3.fromRGB(90, 100, 120), function()
		if not q.Ok then
			return
		end
		if os.clock() < rebirthConfirm then
			rebirthConfirm = 0
			send("Rebirth")
			UI.Close()
		else
			rebirthConfirm = os.clock() + 6
			modalSig = nil
			UI.Refresh(true)
			task.delay(6.1, function()
				if modalOpen == "Rebirth" then
					modalSig = nil
					UI.Refresh(true)
				end
			end)
		end
	end, C.Gold)
end

-- Pet Sell Stand ------------------------------------------------------------------------------------------
local RARE = { Legendary = true, Mythic = true, Secret = true }
local function petName(pet)
	local def = Data.Pet[pet.PetId]
	return (pet.SizeId ~= "Regular" and (pet.SizeId .. " ") or "") .. (pet.MutationId ~= "Plain" and (pet.MutationId .. " ") or "") .. def.Name
end

renderers.SellStand = function(s)
	modalTitle.Text = "Pet Sell Stand"
	setTabs(nil)
	clearBody()
	local q = s.SellQuote
	local qpet
	if q then
		for _, p in ipairs(s.Pets) do
			if p.GUID == q.GUID then
				qpet = p
			end
		end
	end
	if qpet then
		local def = Data.Pet[qpet.PetId]
		local head = label({ Parent = modalBody, Text = ("Sell %s for $%s?"):format(petName(qpet), Format.Money(q.Price)), Font = HEAD, Color = C.Gold, Size = UDim2.new(1, 0, 0, 40), Order = 1, Z = 23, Stroke = true })
		head.TextXAlignment = Enum.TextXAlignment.Center
		if RARE[def.Rarity] then
			local rl = label({ Parent = modalBody, Text = "Rare pet", Font = HEAD, Color = Data.RarityColor(def.Rarity), Size = UDim2.new(1, 0, 0, 26), Order = 2, Z = 23, Stroke = true })
			rl.TextXAlignment = Enum.TextXAlignment.Center
		end
		local l2 = label({ Parent = modalBody, Text = ("You will lose $%s/s\nThis cannot be undone."):format(Format.Rate(qpet.Income)), Font = BODY, Color = C.Text, Size = UDim2.new(1, 0, 0, 52), Order = 3, Z = 23 })
		l2.TextXAlignment = Enum.TextXAlignment.Center
		local row = new("Frame", { Parent = modalBody, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 60), LayoutOrder = 4, ZIndex = 23 })
		new("UIListLayout", { Parent = row, FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 18), SortOrder = Enum.SortOrder.LayoutOrder })
		button({ Parent = row, Text = "Cancel", Order = 1, Color = Color3.fromRGB(110, 120, 140), Size = UDim2.fromOffset(170, 54), Z = 24, OnClick = function()
			send("SellCancel")
		end })
		local ready = (q.ReadyIn or 0) <= 0
		local btn = button({ Parent = row, Text = "Confirm Sale", Order = 2, Color = ready and C.Danger or Color3.fromRGB(90, 100, 120), Size = UDim2.fromOffset(210, 54), Z = 24, OnClick = function()
			send("SellConfirm", { GUID = q.GUID, Token = q.Token })
		end })
		if not ready then
			-- a gomb 2 mp-ig szürke (a szerver is kivárja)
			task.delay(q.ReadyIn + 0.05, function()
				if btn.Parent then
					btn.BackgroundColor3 = C.Danger
				end
			end)
		end
		return
	end
	local list = table.clone(s.Pets)
	table.sort(list, function(a, b)
		return a.Sell < b.Sell
	end)
	local hint = label({ Parent = modalBody, Text = "Pick a pet to get an offer. Star your favorites to protect them.", Font = BODY2, Color = C.Muted, Size = UDim2.new(1, 0, 0, 24), Order = 1, Z = 23 })
	hint.TextXAlignment = Enum.TextXAlignment.Center
	for o, pet in ipairs(list) do
		local def = Data.Pet[pet.PetId]
		local canSell = #list > 1 and not pet.Fav
		local f = card(o + 1, petName(pet), ("%s • $%s/s"):format(def.Rarity, Format.Rate(pet.Income)), pet.Fav and "Protected" or ("Sell $" .. Format.Money(pet.Sell)), canSell and Color3.fromRGB(190, 90, 60) or Color3.fromRGB(90, 100, 120), function()
			if canSell then
				send("SellQuote", { GUID = pet.GUID })
			end
		end, Data.RarityColor(def.Rarity))
		thumb(f, { Kind = "Pet", Def = def, Title = petName(pet), Sub = ("%s • $%s/s • sells for $%s"):format(def.Rarity, Format.Rate(pet.Income), Format.Money(pet.Sell)), Color = Data.RarityColor(def.Rarity) }, 56)
		-- kedvenc csillag (eladásvédelem)
		local star = button({ Parent = f, Text = pet.Fav and "★" or "☆", Color = pet.Fav and C.Gold or Color3.fromRGB(70, 80, 110), Size = UDim2.fromOffset(50, 50), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -182, 0.5, 0), Z = 24, OnClick = function()
			send("FavPet", { GUID = pet.GUID })
		end })
		star:SetAttribute("NoTranslate", true)
	end
	if #list == 0 then
		local l = label({ Parent = modalBody, Text = "You have no pets to sell yet.", Font = BODY, Color = C.Muted, Size = UDim2.new(1, 0, 0, 40), Order = 2, Z = 23 })
		l.TextXAlignment = Enum.TextXAlignment.Center
	end
end

-- Gift Delivery board ------------------------------------------------------------------------------------
renderers.Delivery = function(s)
	modalTitle.Text = "Gift Delivery"
	setTabs(nil)
	clearBody()
	local J = s.Job or {}
	local info = label({ Parent = modalBody, Text = "Carry gifts to 3 stops at the Christmas Market, then come back here for your pay.", Font = BODY, Color = C.Text, Size = UDim2.new(1, 0, 0, 50), Order = 1, Z = 23 })
	info.TextWrapped = true
	info.TextXAlignment = Enum.TextXAlignment.Center
	if J.Active then
		if J.Return then
			local wait = math.max(0, (J.MinRoute or 60) - (J.Elapsed or 0))
			card(2, "All gifts delivered!", ("Reward: $%s"):format(Format.Money(J.Reward or 0)), wait > 0 and ("Wait " .. wait .. "s") or "Finish Route", wait > 0 and Color3.fromRGB(90, 100, 120) or Color3.fromRGB(40, 170, 90), function()
				send("JobFinish")
			end, C.Gold)
		else
			card(2, ("Delivering… %d / %d"):format((J.Next or 1) - 1, J.Total or 3), ("Next: Gift Stop %d • time left %s"):format(J.StopNo or 0, Format.Time(math.max(0, (J.Timeout or 360) - (J.Elapsed or 0)))), nil, nil, nil, C.Focus)
		end
		card(3, "Cancel delivery", "No reward. The cooldown keeps running.", "Cancel", C.Danger, function()
			send("JobCancel")
		end)
	elseif (J.CooldownIn or 0) > 0 then
		card(2, "Next delivery", "The elves are wrapping new gifts.", Format.Time(J.CooldownIn), Color3.fromRGB(90, 100, 120), function() end)
	else
		card(2, "New delivery", ("Reward: $%s"):format(Format.Money(J.Reward or 0)), "Start Delivery", Color3.fromRGB(40, 170, 90), function()
			send("JobStart")
			UI.Close()
		end, C.Gold)
	end
end

stylesTab = "Trails"
local TrailsCfg = require(Shared:WaitForChild("TrailConfig"))
local function renderTrails(s)
	label({ Parent = modalBody, Text = "Trails follow you while you run and make you faster!", Font = BODY, Color = C.Focus, Size = UDim2.new(1, 0, 0, 26), Z = 23, Order = 0 }).TextXAlignment = Enum.TextXAlignment.Center
	local owned = s.TrailsOwned or {}
	for i, t in ipairs(TrailsCfg.List) do
		local have = owned[t.Id] == true
		local on = s.Trail == t.Id
		local g = t.Glow[1][2]
		local accent = Color3.fromRGB(g[1], g[2], g[3])
		local btnText, btnColor, onClick
		if on then
			btnText, btnColor = "Equipped", Color3.fromRGB(80, 90, 110)
			onClick = function()
				send("EquipTrail", { Id = "None" })
			end
		elseif have then
			btnText, btnColor = "Equip", Color3.fromRGB(40, 170, 90)
			onClick = function()
				send("EquipTrail", { Id = t.Id })
			end
		elseif t.Unlock.Kind == "Style" then
			local e = Data.Product[t.Unlock.Product]
			btnText, btnColor = "R$ " .. (e and e.SuggestedRobux or "?"), Color3.fromRGB(40, 160, 90)
			onClick = function()
				send("Product", { Id = t.Unlock.Product })
			end
		else
			btnText, btnColor = "Locked", Color3.fromRGB(70, 74, 90)
		end
		local bonus = "<font color='#85EBBF'>" .. TrailsCfg.BonusText(t) .. "</font>  "
		local f = card(i, t.Name, bonus .. t.Desc .. "  <font color='#FFD45A'>" .. TrailsCfg.UnlockText(t) .. "</font>", btnText, btnColor, onClick, accent)
		-- animált előnézet (rákattintva nagyít)
		f.Size = UDim2.new(1, 0, 0, 92)
		thumb(f, { Kind = "Trail", Id = t.Id, Title = t.Name, Sub = bonus .. t.Desc .. "  <font color='#FFD45A'>" .. TrailsCfg.UnlockText(t) .. "</font>", Color = accent })
		if not have then
			f.BackgroundTransparency = 0.35
		end
	end
end

-- egy Robux-termék kártyája (élő ajánlat-értékekkel, kiemelő felirattal)
robuxCard = function(order, e, q, s)
	local owned = q.Blocked == "Already owned."
	local sub = e.Description
	local function extra(t)
		sub = sub .. "  <font color='#85EBBF'>" .. t .. "</font>"
	end
	if q.Speed then
		extra(("(+%s Speed now)"):format(Format.Money(q.Speed)))
	end
	if q.Cash then
		extra(("(+$%s now)"):format(Format.Money(q.Cash)))
	end
	if e.DurationSeconds and (s.BoostSeconds or 0) > 0 then
		extra(("(%s left)"):format(Format.Time(s.BoostSeconds)))
	end
	if e.ShieldSeconds and not e.OneTime and (s.ShieldIn or 0) > 0 then
		extra(("(%s left)"):format(Format.Time(s.ShieldIn)))
	end
	if e.Id == "SecondChance" and (s.SecondChances or 0) > 0 then
		extra(("(%d stored)"):format(s.SecondChances))
	end
	if e.Id == "PenSlot" then
		extra(("(%d / %d bought)"):format(s.PaidSlots or 0, e.MaxBuys or 3))
	elseif q.Bought and not owned then
		-- ismételhető termék: jelezzük, hogy már megvette (újra megvehető)
		extra(("(%dx bought)"):format(q.Bought))
	end
	local col = owned and Color3.fromRGB(80, 90, 110) or (q.Blocked and Color3.fromRGB(110, 115, 135) or Color3.fromRGB(40, 160, 90))
	local f = card(order, e.Name, sub, owned and "Owned" or ("R$ " .. e.SuggestedRobux), col, function()
		if not owned then
			send("Product", { Id = e.Id })
		end
	end, C.Gold)
	if e.Category == "Bundle" then
		f.Size = UDim2.new(1, 0, 0, 100)
		for _, l in ipairs(f:GetChildren()) do
			if l:IsA("TextLabel") and l.Position.Y.Offset > 30 then
				l.Size = UDim2.new(l.Size.X.Scale, l.Size.X.Offset, 0, 56)
			end
		end
	end
	-- előnézet: motoros futópad, csík, kunyhó-stílus vagy ikon
	local spec = { Title = e.Name, Sub = sub, Color = C.Gold }
	local trailId
	for _, t in ipairs(TrailsCfg.List) do
		if t.Unlock and t.Unlock.Product == e.Id then
			trailId = t.Id
		end
	end
	if trailId then
		spec.Kind, spec.Id = "Trail", trailId
	elseif e.Model and Config.Models[e.Model] then
		spec.Kind, spec.Recipe, spec.AI, spec.Height = "Recipe", Config.Models[e.Model], e.Model, 7.5
	elseif e.Cosmetic == "LanternLodge" and Config.Models.Lantern then
		spec.Kind, spec.Recipe = "Recipe", Config.Models.Lantern
	else
		local icon = ICON.Gift
		if e.TrainingMultiplier or e.SpeedPercent or e.RunBoostSeconds then
			icon = ICON.Speed
		elseif e.IncomeMinutes or e.CashMultiplier or e.CashBonus then
			icon = ICON.Cash
		elseif e.ShieldSeconds or e.Id == "SecondChance" then
			icon = ICON.Lock
		elseif e.Id == "InstantHatch" or e.Id == "HatchAll" or e.HatchSpeed or e.ExtraHatchers or e.Id == "PenSlot" then
			icon = ICON.Egg
		end
		spec.Kind, spec.Image = "Image", icon
	end
	thumb(f, spec)
	if q.Odds and not owned then
		local buy = f:FindFirstChild("Button")
		if buy then
			buy.Position = UDim2.new(1, -12, 0.5, -14) -- hely az Odds gombnak alatta
		end
		button({ Parent = f, Text = "Odds", Color = Color3.fromRGB(70, 120, 190), Size = UDim2.fromOffset(160, 28), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -6), MaxText = 16, Z = 26, OnClick = function()
			showOdds(e)
		end })
	end
	if e.Badge and not owned then
		local bd = label({ Parent = f, Text = e.Badge, Font = HEAD, Color = Color3.new(1, 1, 1), Size = UDim2.fromOffset(150, 22), Position = UDim2.new(1, -162, 0, -6), AlignX = Enum.TextXAlignment.Center, Stroke = true, MaxText = 15, Z = 27 })
		bd.BackgroundTransparency = 0
		bd.BackgroundColor3 = Color3.fromRGB(225, 55, 70)
		corner(8).Parent = bd
	end
	return f
end

-- Jutalmazott videóreklám (csak ha a Roblox épp tud reklámot adni ennek a játékosnak) ---------------------------
-- A gomb előtt mindig kiírjuk, mi a jutalom (Roblox-szabály); a reklámot csak a játékos indíthatja el.
local AdService = game:GetService("AdService")
local AD_REWARD = "RunBoost3" -- ugyanaz, mint a szerveren (Shop.AdReward)
local AD_TITLE, AD_TEXT = "Free Speed Boost", "Watch a short video ad: +25% run speed for 3 minutes."
local adReady, adChecked, adChecking = false, -1e9, false
local adBtn

local function checkAd(force)
	if adChecking or (not force and os.clock() - adChecked < 30) then
		return
	end
	adChecking = true
	task.spawn(function()
		local ok, r = pcall(AdService.GetAdAvailabilityNowAsync, AdService, Enum.AdFormat.RewardedVideo)
		local now = ok and r ~= nil and r.AdAvailabilityResult == Enum.AdAvailabilityResult.IsAvailable
		adChecked, adChecking = os.clock(), false
		if adBtn then
			adBtn.Visible = now
		end
		if now ~= adReady then
			adReady = now
			if modalOpen == "Styles" then
				UI.Refresh(true)
			end
		end
	end)
end

local function watchAd()
	if not adReady then
		return UI.Toast("No ad available right now. Try again later.", "Warn")
	end
	adReady, adChecked = false, os.clock()
	if adBtn then
		adBtn.Visible = false
	end
	send("WatchAd")
	if modalOpen == "Styles" then
		UI.Refresh(true)
	end
end

local function adCard(s)
	checkAd(false)
	if not adReady or not Data.Product[AD_REWARD] then
		return
	end
	local f = card(0, AD_TITLE, AD_TEXT, "Watch ad", C.Primary, watchAd, C.Gold)
	thumb(f, { Kind = "Image", Image = ICON.Speed, Title = AD_TITLE, Sub = AD_TEXT, Color = C.Gold })
	local b = f:FindFirstChild("Button")
	if b then
		pcall(AdService.RegisterAdOpportunityAsync, AdService, b)
	end
end

-- kis "+Reward" gomb a Shop fölött; a megerősítő ablak írja le a jutalmat
function UI.BuildAdButton()
	adBtn = button({ Parent = gui, Name = "AdRewardBtn", Text = "+Reward", Color = Color3.fromRGB(225, 55, 150), Size = UDim2.fromOffset(130, 40), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 0.42, -118), Radius = 12, MaxText = 22, OnClick = function()
		UI.ShowPopup(AD_TITLE, AD_TEXT, C.Gold, { { "Watch ad", C.Primary, watchAd }, { "Later", Color3.fromRGB(110, 115, 135) } })
	end })
	adBtn.Visible = false
	pcall(AdService.RegisterAdOpportunityAsync, AdService, adBtn)
	-- 8 mp-enként egy kis ugrás + felvillanás, hogy észrevegyék (de ne zavarjon)
	local home = adBtn.Position
	local glint = new("Frame", { Parent = adBtn, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3 }, { corner(12) })
	task.spawn(function()
		while adBtn.Parent do
			task.wait(8)
			if adBtn.Visible then
				TweenService:Create(adBtn, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = home + UDim2.fromOffset(0, -9) }):Play()
				glint.BackgroundTransparency = 0.45
				TweenService:Create(glint, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
				task.wait(0.16)
				TweenService:Create(adBtn, TweenInfo.new(0.45, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { Position = home }):Play()
			end
		end
	end)
	task.spawn(function()
		while adBtn.Parent do
			if not adReady then
				checkAd(true)
			end
			task.wait(60)
		end
	end)
end

renderers.Styles = function(s)
	modalTitle.Text = stylesTab == "Trails" and "Styles & Trails" or "Robux Shop"
	setTabs({ { "Trails", "Trails" }, { "Robux", "Robux Shop" } }, stylesTab, function(id)
		stylesTab = id
		UI.Refresh(true)
	end)
	clearBody()
	if stylesTab == "Trails" then
		return renderTrails(s)
	end
	label({ Parent = modalBody, Text = "All biomes and pets can be earned for free.", Font = BODY, Color = C.Focus, Size = UDim2.new(1, 0, 0, 26), Z = 23, Order = 0 }).TextXAlignment = Enum.TextXAlignment.Center
	local MON = Config.Monetization
	local Q = s.Quotes or {}
	local o = 0
	adCard(s)
	for _, cat in ipairs(MON.Categories) do
		local any = false
		for _, e in ipairs(MON.Entries) do
			if e.Category == cat.Id then
				any = true
			end
		end
		if any then
			o += 1
			label({ Parent = modalBody, Text = cat.Name, Font = HEAD, Color = C.Gold, Size = UDim2.new(1, 0, 0, 36), Order = o, Z = 23, Stroke = true }).TextXAlignment = Enum.TextXAlignment.Left
			for _, e in ipairs(MON.Entries) do
				if e.Category == cat.Id and not (Q[e.Id] or {}).Hidden then
					o += 1
					robuxCard(o, e, Q[e.Id] or {}, s)
				end
			end
		end
	end
end

-- Napi kerék + játékidő-ajándékok ----------------------------------------------------------------------
local RC = require(Shared:WaitForChild("RewardsConfig"))
local wheelRot = 0
local wheelSpinning = false
local function eggName(id)
	local e = Data.Egg[id]
	return e and e.Name or id, e and e.Rarity or nil
end

renderers.Wheel = function(s)
	modalTitle.Text = "Daily Wheel"
	setTabs(nil)
	clearBody()
	local D = s.Daily or {}
	local n = #RC.Wheel
	local R = 150 -- a kerék sugara
	local holder = new("Frame", { Parent = modalBody, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 2 * R + 40), LayoutOrder = 1, ZIndex = 23 })
	local wheel = new("Frame", { Parent = holder, Name = "Wheel", BackgroundColor3 = OUTLINE, Size = UDim2.fromOffset(2 * R, 2 * R), Position = UDim2.fromOffset(10, 30), Rotation = wheelRot, ZIndex = 23 }, { corner(R), stroke(OUTLINE, 6, 0) })
	local seg = 360 / n
	-- cikkek: sűrű, sugárirányú "küllőkből" kitöltve (a Roblox UI-ban nincs körcikk)
	local step = 2.5
	local w = math.ceil(2 * (R - 3) * math.tan(math.rad(step / 2))) + 2
	for i, it in ipairs(RC.Wheel) do
		local col = Color3.fromRGB(it.Color[1], it.Color[2], it.Color[3])
		local a0 = (i - 1) * seg - seg / 2
		for k = 0, math.floor(seg / step) - 1 do
			local spoke = new("Frame", { Parent = wheel, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, 2 * (R - 3)), Rotation = a0 + (k + 0.5) * step, ZIndex = 24 })
			new("Frame", { Parent = spoke, BackgroundColor3 = (k % 2 == 0) and col or col:Lerp(Color3.new(1, 1, 1), 0.08), BorderSizePixel = 0, Size = UDim2.fromScale(1, 0.5), ZIndex = 24 })
		end
	end
	-- válaszvonalak a cikkek között
	for k = 0, n / 2 - 1 do
		new("Frame", { Parent = wheel, BackgroundColor3 = OUTLINE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 2 * R - 4), Rotation = (k + 0.5) * seg, ZIndex = 25 })
	end
	-- feliratok sugárirányban, sosem fejjel lefelé
	for i, it in ipairs(RC.Wheel) do
		local a = (i - 1) * seg
		local box = new("Frame", { Parent = wheel, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(2 * R, 2 * R), Rotation = a, ZIndex = 26 })
		local l = label({ Parent = box, Text = it.Name, Font = HEAD, Size = UDim2.fromOffset(R - 46, 34), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(R, R - (R + 24) / 2 - 4), AlignX = Enum.TextXAlignment.Center, Stroke = true, MaxText = 15, Z = 27 })
		l.Rotation = (a < 180) and -90 or 90
	end
	-- középső gomb és mutató
	new("Frame", { Parent = wheel, BackgroundColor3 = C.Gold, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(46, 46), ZIndex = 28 }, { corner(23), stroke(OUTLINE, 4, 0) })
	local ptr = new("Frame", { Parent = holder, BackgroundColor3 = C.Gold, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(10 + R, 26), Size = UDim2.fromOffset(26, 26), Rotation = 45, ZIndex = 29 }, { corner(4), stroke(OUTLINE, 3, 0) })
	new("Frame", { Parent = holder, BackgroundColor3 = C.Gold, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(10 + R, 24), Size = UDim2.fromOffset(30, 14), ZIndex = 30 }, { corner(4) })
	refs.WheelFrame = wheel
	-- esélyek: színes sorok
	local total = RC.WheelTotal()
	local x0 = 2 * R + 36
	label({ Parent = holder, Text = "ODDS", Font = HEAD, Color = C.Gold, Size = UDim2.new(1, -x0, 0, 30), Position = UDim2.fromOffset(x0, 24), Stroke = true, Z = 24 })
	for i, it in ipairs(RC.Wheel) do
		local y = 58 + (i - 1) * 25
		new("Frame", { Parent = holder, BackgroundColor3 = Color3.fromRGB(it.Color[1], it.Color[2], it.Color[3]), Position = UDim2.fromOffset(x0, y + 4), Size = UDim2.fromOffset(16, 16), ZIndex = 24 }, { corner(5), stroke(OUTLINE, 2, 0) })
		label({ Parent = holder, Text = it.Name, Font = BODY2, Size = UDim2.new(1, -x0 - 90, 0, 22), Position = UDim2.fromOffset(x0 + 24, y + 1), MaxText = 16, Z = 24 })
		label({ Parent = holder, Text = ("%.1f%%"):format(it.Weight / total * 100), Font = HEAD, Color = C.Gold, Size = UDim2.fromOffset(70, 22), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, y + 1), AlignX = Enum.TextXAlignment.Right, Stroke = true, MaxText = 16, Z = 24 })
	end
	local can = D.CanSpin and not wheelSpinning
	button({ Parent = holder, Text = can and "SPIN!" or ("Next spin in " .. Format.Time(D.NextReset or 0)), Color = can and C.Primary or Color3.fromRGB(90, 100, 120), Size = UDim2.new(1, -x0 - 6, 0, 56), Position = UDim2.fromOffset(x0, 58 + n * 25 + 12), MaxText = can and 30 or 18, Z = 24, OnClick = function()
		if can then
			wheelSpinning = true
			send("Spin")
		end
	end })
end

local giftTab = "Gifts"
-- jutalom-előnézet a kártyán: dísz → 3D gömbdísz, cím → csík, pénz/boost → ikon
local function rewardThumb(f, rewards)
	local r
	for _, x in ipairs(rewards) do
		if x.Kind == "Egg" or x.Kind == "Title" or not r then
			r = x
			if x.Kind == "Egg" then
				break
			end
		end
	end
	if not r then
		return
	end
	local desc = RC.DescribeAll(rewards, eggName)
	if r.Kind == "Egg" and Data.Egg[r.EggId] then
		local e = Data.Egg[r.EggId]
		thumb(f, { Kind = "Egg", Def = e, Title = e.Name, Sub = e.Rarity .. " ornament  •  " .. desc, Color = Data.RarityColor(e.Rarity) }, 110)
		return
	end
	if r.Kind == "Title" then
		for _, t in ipairs(TrailsCfg.List) do
			if t.Unlock and t.Unlock.Kind == "Title" and t.Unlock.Value == r.Id then
				thumb(f, { Kind = "Trail", Id = t.Id, Title = t.Name, Sub = desc }, 110)
				return
			end
		end
	end
	thumb(f, { Kind = "Image", Image = r.Kind == "Cash" and ICON.Cash or (r.Kind == "Boost" and ICON.Speed or ICON.Gift), Title = desc, Sub = "" }, 110)
end

local function renderQuests(s)
	local D = s.Daily or {}
	label({ Parent = modalBody, Text = ("New quests in %s"):format(Format.Time(D.NextReset or 0)), Font = BODY, Color = C.Focus, Size = UDim2.new(1, 0, 0, 28), Z = 23, Order = 0 }).TextXAlignment = Enum.TextXAlignment.Center
	for i, q in ipairs(D.Quests or {}) do
		local done = q.Prog >= q.Target
		local st = q.Claimed and "open" or (done and "ready" or "locked")
		local f = giftCard(i, q.Text, "Reward: " .. RC.Describe(q.Reward, eggName), st, q.Claimed and "Opened" or (done and "OPEN!" or (q.Prog .. " / " .. q.Target)), function()
			if done and not q.Claimed then
				send("ClaimQuest", { Id = q.Id })
			end
		end, done and C.Gold or nil)
		rewardThumb(f, { q.Reward })
		-- haladási csík
		local bar = new("Frame", { Parent = f, BackgroundColor3 = Color3.fromRGB(30, 40, 70), Size = UDim2.new(1, -250, 0, 8), Position = UDim2.new(0, 96, 1, -12), ZIndex = 24 }, { corner(4) })
		new("Frame", { Parent = bar, BackgroundColor3 = done and C.Gold or Color3.fromRGB(110, 200, 255), Size = UDim2.fromScale(math.clamp(q.Prog / math.max(1, q.Target), 0, 1), 1), ZIndex = 25 }, { corner(4) })
	end
end

local function renderSeals(s)
	local D = s.Daily or {}
	local step, open = D.SealStep or 0, D.SealOpen
	label({ Parent = modalBody, Text = "Log in on different days to break the next seal. Missing a day never resets!", Font = BODY, Color = C.Focus, Size = UDim2.new(1, 0, 0, 40), Z = 23, Order = 0 }).TextXAlignment = Enum.TextXAlignment.Center
	local grid = new("Frame", { Parent = modalBody, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 250), LayoutOrder = 1, ZIndex = 23 })
	new("UIGridLayout", { Parent = grid, CellSize = UDim2.fromOffset(118, 118), CellPadding = UDim2.fromOffset(10, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })
	for i, r in ipairs(RC.Seals) do
		local past = i < step or (i == step and not open)
		local now = i == step and open
		local col = now and C.Gold or (past and Color3.fromRGB(70, 170, 90) or Color3.fromRGB(60, 70, 110))
		local b = button({ Parent = grid, Text = "", Color = col, Order = i, Radius = 18, Z = 24, OnClick = function()
			if now then
				send("ClaimSeal")
			end
		end })
		label({ Parent = b, Text = "Day " .. i, Font = HEAD, Size = UDim2.new(1, -10, 0, 30), Position = UDim2.fromOffset(5, 6), AlignX = Enum.TextXAlignment.Center, Stroke = true, Z = 26 })
		label({ Parent = b, Text = RC.Describe(r, eggName) .. (r.Extra and (" + " .. RC.Describe(r.Extra, eggName)) or ""), Font = BODY2, Size = UDim2.new(1, -12, 0, 44), Position = UDim2.fromOffset(6, 38), AlignX = Enum.TextXAlignment.Center, MaxText = 14, Z = 26 })
		label({ Parent = b, Text = past and "DONE" or (now and "OPEN!" or ""), Font = HEAD, Color = now and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(200, 255, 200), Size = UDim2.new(1, -10, 0, 26), Position = UDim2.new(0, 5, 1, -32), AlignX = Enum.TextXAlignment.Center, Stroke = true, Z = 26 })
		if now then
			local sc = b:FindFirstChildOfClass("UIScale")
			TweenService:Create(sc, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.07 }):Play()
		end
	end
end

renderers.Calendar = function(s)
	modalTitle.Text = giftTab == "Quests" and "Daily Quests" or (giftTab == "Seals" and "7-Day Seals" or "Playtime Gifts")
	local RB = (s.Daily and s.Daily.ReadyBy) or {}
	setTabs({ { "Gifts", "Playtime", RB.Gifts }, { "Quests", "Quests", RB.Quests }, { "Seals", "7 Days", RB.Seals } }, giftTab, function(id)
		giftTab = id
		UI.Refresh(true)
	end)
	clearBody()
	if giftTab == "Quests" then
		return renderQuests(s)
	elseif giftTab == "Seals" then
		return renderSeals(s)
	end
	local D = s.Daily or {}
	local ps = D.PlaySeconds or 0
	label({ Parent = modalBody, Text = ("Played today: %s   •   resets in %s"):format(Format.Time(ps), Format.Time(D.NextReset or 0)), Font = BODY, Color = C.Focus, Size = UDim2.new(1, 0, 0, 28), Z = 23, Order = 0 }).TextXAlignment = Enum.TextXAlignment.Center
	for i, row in ipairs(RC.Playtime) do
		local claimed = D.Claimed and D.Claimed[i]
		local ready = not claimed and ps >= row.Minutes * 60
		local name = row.Minutes >= 60 and ((row.Minutes // 60) .. (row.Minutes >= 120 and " hours" or " hour")) or (row.Minutes .. " min")
		local accent = i >= 11 and Color3.fromRGB(255, 120, 220) or (i >= 8 and C.Gold or nil)
		-- átvehető elöl, zárt középen, kinyitott a végén
		local gf = giftCard((ready and 0 or (claimed and 200 or 100)) + i, name, RC.DescribeAll(row.Rewards, eggName), claimed and "open" or (ready and "ready" or "locked"), claimed and "Opened" or (ready and "OPEN!" or Format.Time(row.Minutes * 60 - ps)), function()
			if ready then
				send("ClaimPlay", { Index = i })
			end
		end, accent)
		rewardThumb(gf, row.Rewards)
	end
end

-- Beállítások: hangerők + nyelv (zászlókkal) ------------------------------------------------------------
settingsLocal = settingsLocal or { Music = 0.6, Sfx = 1, Lang = "en", Guide = true }
local settingsSendAt = 0
local function saveSettings()
	settingsSendAt = os.clock()
	local my = settingsSendAt
	task.delay(0.6, function()
		if my == settingsSendAt then
			send("SetSettings", settingsLocal)
		end
	end)
end

-- zászlók egyszerű sávokból (nincs emoji a UI-ban)
local function flag(parent, code: string, size: UDim2, pos: UDim2, z: number)
	local f = new("Frame", { Parent = parent, Name = "Flag", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true, Size = size, Position = pos, ZIndex = z }, { corner(6) })
	local function band(col, y0, h)
		new("Frame", { Parent = f, BackgroundColor3 = col, BorderSizePixel = 0, Position = UDim2.fromScale(0, y0), Size = UDim2.fromScale(1, h), ZIndex = z })
	end
	if code == "hu" then
		band(Color3.fromRGB(205, 42, 62), 0, 1 / 3)
		band(Color3.new(1, 1, 1), 1 / 3, 1 / 3)
		band(Color3.fromRGB(67, 111, 77), 2 / 3, 1 / 3)
	elseif code == "de" then
		band(Color3.fromRGB(20, 20, 20), 0, 1 / 3)
		band(Color3.fromRGB(221, 0, 0), 1 / 3, 1 / 3)
		band(Color3.fromRGB(255, 206, 0), 2 / 3, 1 / 3)
	elseif code == "ru" or code == "sk" then
		band(Color3.new(1, 1, 1), 0, 1 / 3)
		band(Color3.fromRGB(11, 78, 162), 1 / 3, 1 / 3)
		band(Color3.fromRGB(238, 28, 37), 2 / 3, 1 / 3)
		if code == "sk" then
			-- címer: piros pajzs fehér kettős kereszttel, kék dombokkal
			local sh = new("Frame", { Parent = f, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.34, 0.5), Size = UDim2.fromScale(0.3, 0.7), ZIndex = z + 1 }, { corner(5) })
			local red = new("Frame", { Parent = sh, BackgroundColor3 = Color3.fromRGB(238, 28, 37), BorderSizePixel = 0, Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), ZIndex = z + 2 }, { corner(4) })
			new("Frame", { Parent = red, BackgroundColor3 = Color3.fromRGB(11, 78, 162), BorderSizePixel = 0, Position = UDim2.fromScale(0, 0.72), Size = UDim2.fromScale(1, 0.28), ZIndex = z + 3 }, { corner(4) })
			local wc = Color3.new(1, 1, 1)
			new("Frame", { Parent = red, BackgroundColor3 = wc, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.fromScale(0.14, 0.62), ZIndex = z + 4 })
			new("Frame", { Parent = red, BackgroundColor3 = wc, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.22), Size = UDim2.fromScale(0.5, 0.1), ZIndex = z + 4 })
			new("Frame", { Parent = red, BackgroundColor3 = wc, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.7, 0.1), ZIndex = z + 4 })
		end
	else -- en: Union Jack egyszerűsítve
		f.BackgroundColor3 = Color3.fromRGB(1, 33, 105)
		for _, rot in ipairs({ 33, -33 }) do
			new("Frame", { Parent = f, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1.4, 0, 0.18, 0), Rotation = rot, ZIndex = z })
			new("Frame", { Parent = f, BackgroundColor3 = Color3.fromRGB(200, 16, 46), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1.4, 0, 0.07, 0), Rotation = rot, ZIndex = z })
		end
		new("Frame", { Parent = f, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 0.34), ZIndex = z + 1 })
		new("Frame", { Parent = f, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.22, 1), ZIndex = z + 1 })
		new("Frame", { Parent = f, BackgroundColor3 = Color3.fromRGB(200, 16, 46), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 0.2), ZIndex = z + 2 })
		new("Frame", { Parent = f, BackgroundColor3 = Color3.fromRGB(200, 16, 46), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.13, 1), ZIndex = z + 2 })
	end
	new("UIStroke", { Parent = f, Color = OUTLINE, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	return f
end
UI.Flag = flag

-- vízszintes csúszka 0..1
local function slider(parent, value: number, order: number, onChange)
	local row = new("Frame", { Parent = parent, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = order, ZIndex = 23 })
	local track = new("TextButton", { Parent = row, Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromRGB(30, 44, 86), Position = UDim2.fromOffset(4, 11), Size = UDim2.new(1, -100, 0, 12), ZIndex = 24 }, { corner(6), stroke(OUTLINE, 2, 0) })
	local fill = new("Frame", { Parent = track, BackgroundColor3 = C.Gold, BorderSizePixel = 0, Size = UDim2.fromScale(value, 1), ZIndex = 25 }, { corner(6) })
	local knob = new("Frame", { Parent = track, BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(value, 0.5), Size = UDim2.fromOffset(26, 26), ZIndex = 26 }, { corner(13), stroke(OUTLINE, 3, 0) })
	local pct = label({ Parent = row, Text = math.floor(value * 100 + 0.5) .. "%", Font = HEAD, Color = C.Gold, Size = UDim2.fromOffset(66, 30), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), AlignX = Enum.TextXAlignment.Right, Stroke = true, Z = 24 })
	pct:SetAttribute("NoTranslate", true)
	local dragging = false
	local function set(x: number)
		local v = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		v = math.floor(v * 20 + 0.5) / 20
		fill.Size = UDim2.fromScale(v, 1)
		knob.Position = UDim2.fromScale(v, 0.5)
		pct.Text = math.floor(v * 100 + 0.5) .. "%"
		onChange(v)
	end
	track.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			set(io.Position.X)
		end
	end)
	-- globális figyelők: a sor megsemmisülésekor (panel újraépítése) lecsatlakoznak, nem halmozódnak
	local conns = {}
	table.insert(conns, UserInputService.InputChanged:Connect(function(io)
		if dragging and (io.UserInputType == Enum.UserInputType.MouseMovement or io.UserInputType == Enum.UserInputType.Touch) then
			set(io.Position.X)
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
	row.Destroying:Connect(function()
		for _, c in ipairs(conns) do
			c:Disconnect()
		end
	end)
	return row
end

renderers.Settings = function(s)
	modalTitle.Text = "Settings"
	setTabs(nil)
	clearBody()
	local function head(text, order)
		label({ Parent = modalBody, Text = text, Font = HEAD, Color = C.Gold, Size = UDim2.new(1, 0, 0, 30), Order = order, Stroke = true, Z = 23 })
	end
	head("Music", 1)
	slider(modalBody, settingsLocal.Music or 0.6, 2, function(v)
		settingsLocal.Music = v
		UI.SetVolumes(v, nil)
		saveSettings()
	end)
	head("Sound effects", 3)
	slider(modalBody, settingsLocal.Sfx or 1, 4, function(v)
		settingsLocal.Sfx = v
		UI.SetVolumes(nil, v)
		saveSettings()
	end)
	head("Language", 5)
	local grid = new("Frame", { Parent = modalBody, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 120), LayoutOrder = 6, ZIndex = 23 })
	new("UIGridLayout", { Parent = grid, CellSize = UDim2.fromOffset(112, 112), CellPadding = UDim2.fromOffset(10, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })
	for i, code in ipairs(Lang.Codes) do
		local on = (settingsLocal.Lang or "en") == code
		local b = button({ Parent = grid, Text = "", Color = on and C.Gold or C.Card, Order = i, Radius = 16, Z = 24, OnClick = function()
			settingsLocal.Lang = code
			Lang.Set(code)
			saveSettings()
			modalSig = nil
			UI.Refresh(true)
		end })
		flag(b, code, UDim2.fromOffset(78, 52), UDim2.fromOffset(17, 12), 26)
		local nm = label({ Parent = b, Text = Lang.Names[code], Font = HEAD, Size = UDim2.new(1, -10, 0, 26), Position = UDim2.new(0, 5, 1, -36), AlignX = Enum.TextXAlignment.Center, Stroke = true, MaxText = 18, Z = 26 })
		nm:SetAttribute("NoTranslate", true)
	end
	-- útmutató: a súgó-felirat és a sárga jelzőcsík ki/bekapcsolása, a tutorial újraindítása
	head("Tutorial guide", 7)
	local row = new("Frame", { Parent = modalBody, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56), LayoutOrder = 8, ZIndex = 23 })
	new("UIListLayout", { Parent = row, FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder })
	local on = settingsLocal.Guide ~= false
	button({ Parent = row, Text = on and "Guide: ON" or "Guide: OFF", Color = on and Color3.fromRGB(40, 170, 90) or Color3.fromRGB(110, 115, 135), Size = UDim2.fromOffset(200, 52), Order = 1, Z = 24, OnClick = function()
		settingsLocal.Guide = not (settingsLocal.Guide ~= false)
		send("SetSettings", { Guide = settingsLocal.Guide })
		modalSig = nil
		UI.Refresh(true)
	end })
	button({ Parent = row, Text = "Show tutorial again", Color = C.Primary, Size = UDim2.fromOffset(240, 52), Order = 2, Z = 24, OnClick = function()
		settingsLocal.Guide = true
		send("SetSettings", { RestartGuide = true })
		UI.Close()
	end })
	-- kódok, barát-meghívás, Roblox-csoport (Social.luau)
	head("Codes & Friends", 9)
	local codeRow = new("Frame", { Parent = modalBody, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56), LayoutOrder = 10, ZIndex = 23 })
	new("UIListLayout", { Parent = codeRow, FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder })
	local box = Instance.new("TextBox")
	box:SetAttribute("NoTranslate", true)
	box.BackgroundColor3 = C.Card
	box.Size = UDim2.fromOffset(240, 48)
	box.PlaceholderText = "Enter code"
	box.Text = ""
	box.Font = HEAD
	box.TextScaled = true
	box.TextColor3 = C.Text
	box.ClearTextOnFocus = false
	box.ZIndex = 24
	box.LayoutOrder = 1
	corner(12).Parent = box
	stroke(OUTLINE, 3, 0).Parent = box
	new("UITextSizeConstraint", { Parent = box, MaxTextSize = 22 })
	new("UIPadding", { Parent = box, PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) })
	box.Parent = codeRow
	button({ Parent = codeRow, Text = "Redeem", Color = Color3.fromRGB(40, 170, 90), Size = UDim2.fromOffset(150, 52), Order = 2, Z = 24, OnClick = function()
		send("RedeemCode", { Code = box.Text })
		box.Text = ""
	end })
	local socRow = new("Frame", { Parent = modalBody, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56), LayoutOrder = 11, ZIndex = 23 })
	new("UIListLayout", { Parent = socRow, FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder })
	button({ Parent = socRow, Text = "Invite friends", Color = C.Primary, Size = UDim2.fromOffset(220, 52), Order = 1, Z = 24, OnClick = function()
		local SocialService = game:GetService("SocialService")
		local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
		if ok and can then
			pcall(SocialService.PromptGameInvite, SocialService, player)
		else
			UI.Toast("Invites are not available on this account.", "Warn")
		end
	end })
	local g = s.Group
	if g and g.Id > 0 then
		button({ Parent = socRow, Text = g.In and "Group bonus: +10% Cash" or "Join group: +10% Cash", Color = g.In and Color3.fromRGB(110, 115, 135) or C.Gold, Size = UDim2.fromOffset(240, 52), Order = 2, Z = 24, OnClick = function()
			if not g.In then
				pcall(game:GetService("GroupService").PromptJoinAsync, game:GetService("GroupService"), g.Id)
			end
		end })
	end
	label({ Parent = modalBody, Text = "Friends who join from your invite give you Cash and a 2x Boost!", Font = BODY2, Color = C.Muted, Size = UDim2.new(1, 0, 0, 24), Order = 12, Z = 23, AlignX = Enum.TextXAlignment.Center, MaxText = 16 })
end

function UI.GuideOn(): boolean
	return settingsLocal == nil or settingsLocal.Guide ~= false
end

function UI.SpinResult(d)
	if modalOpen ~= "Wheel" then
		UI.Open("Wheel")
	end
	wheelSpinning = true
	modalSig = "spin"
	local wheel = refs.WheelFrame
	local n = #RC.Wheel
	local a = (d.Index - 1) / n * 360
	local target = wheelRot + 360 * 5 + ((-a - wheelRot) % 360)
	local done = function()
		wheelRot = target % 360
		wheelSpinning = false
		modalSig = nil
		UI.Toast("You won: " .. tostring(d.Text) .. "!", "Good")
		UI.PlaySound("Level")
		UI.Refresh(true)
	end
	if wheel and wheel.Parent then
		local tw = TweenService:Create(wheel, TweenInfo.new(4.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Rotation = target })
		tw.Completed:Connect(done)
		tw:Play()
	else
		done()
	end
end

function UI.Open(id: string)
	if not renderers[id] or not state then
		return
	end
	modalOpen = id
	modalSig = nil
	if id == "Calendar" then
		-- ha a mostani fülön nincs átvehető, ugorjunk oda, ahol van
		local RB = (state.Daily and state.Daily.ReadyBy) or {}
		if (RB[giftTab] or 0) == 0 then
			for _, t in ipairs({ "Gifts", "Quests", "Seals" }) do
				if (RB[t] or 0) > 0 then
					giftTab = t
					break
				end
			end
		end
	end
	modal.Visible = true
	refs.Shade.Visible = true
	modal.Size = UDim2.fromOffset(isSmall() and 360 or 680, isSmall() and 420 or 520)
	UI.Refresh(true)
end

function UI.Close()
	modalOpen = nil
	modal.Visible = false
	refs.Shade.Visible = false
end

function UI.IsOpen()
	return modalOpen ~= nil
end

-- re-render the modal only when relevant state changed
local function signature(s)
	if modalOpen == "Shop" then
		local lk = {}
		for k in pairs(s.Licenses or {}) do
			table.insert(lk, k)
		end
		table.sort(lk)
		return table.concat({ shopTab, s.TreadmillTier, s.Slots, s.Hatchers, s.HouseTier, s.LauncherTier, s.Biome or 1, s.License or 1, table.concat(lk, ","), s.LicenseCredit or 0, string.format("%.2f", s.TrainRate or 0), math.floor(math.log10(math.max(1, s.Cash)) * 20) }, "|")
	elseif modalOpen == "Pen" then
		local parts = { #s.Pets, #s.Eggs, s.Slots, math.floor(s.Cash / 100) }
		for _, e in ipairs(s.Eggs) do
			table.insert(parts, e.GUID .. math.floor(e.HatchRemaining) .. tostring(e.Raided))
		end
		for _, pet in ipairs(s.Pets) do
			table.insert(parts, pet.GUID .. math.floor((pet.ShieldLeft or 0) / 60) .. tostring(pet.Raided))
		end
		return table.concat(parts, "|")
	elseif modalOpen == "Index" then
		return tostring(#s.Collection) .. "|" .. #(s.IndexClaims or {})
	elseif modalOpen == "Rebirth" then
		local q = s.RebirthReq
		return table.concat({ s.Rebirths, q and tostring(q.Ok) or "", q and q.PetGUID or "", q and math.floor(q.Have.Cash / 1000) or 0 }, "|")
	elseif modalOpen == "SellStand" then
		local q = s.SellQuote
		return table.concat({ #s.Pets, q and (q.GUID .. q.Token) or "-" }, "|")
	elseif modalOpen == "Workshop" or modalOpen == "Inventory" then
		local G = s.Gear or {}
		local n = 0
		for _, set in ipairs({ G.Weapons or {}, G.Snowballs or {}, G.Specials or {} }) do
			for _ in pairs(set) do
				n += 1
			end
		end
		return table.concat({ workshopTab, invTab, n, G.Weapon or "", G.Snowball or "", G.Special or "", s.Biome or 1, math.floor(math.log10(math.max(1, s.Cash)) * 20) }, "|")
	elseif modalOpen == "Delivery" then
		local J = s.Job or {}
		return table.concat({ tostring(J.Active), tostring(J.Return), J.Next or 0, math.floor(J.CooldownIn or 0), math.floor(J.Elapsed or 0), J.Reward or 0 }, "|")
	elseif modalOpen == "Styles" then
		local owned = {}
		for id in pairs(s.TrailsOwned or {}) do
			table.insert(owned, id)
		end
		table.sort(owned)
		local qk = {}
		for _, e in ipairs(Config.Monetization.Entries) do
			local q = (s.Quotes or {})[e.Id] or {}
			table.insert(qk, (q.Blocked or "") .. (q.Bought or "") .. (q.Speed or "") .. (q.Cash and math.floor(math.log10(math.max(1, q.Cash)) * 40) or ""))
		end
		return table.concat({ stylesTab, tostring(s.Pass), math.floor(s.BoostSeconds / 5), tostring(s.Trail), table.concat(owned, ","), table.concat(qk, ","), s.SecondChances or 0, s.PaidSlots or 0, math.floor((s.ShieldIn or 0) / 5) }, "|")
	elseif modalOpen == "Wheel" then
		return wheelSpinning and "spin" or tostring(s.Daily and s.Daily.CanSpin)
	elseif modalOpen == "Calendar" then
		local D = s.Daily or {}
		local parts = { giftTab, math.floor((D.PlaySeconds or 0) / 15), tostring(D.SealStep), tostring(D.SealOpen), D.Ready or 0 }
		for _, q in ipairs(D.Quests or {}) do
			table.insert(parts, q.Id .. q.Prog .. tostring(q.Claimed))
		end
		for i, c in ipairs(D.Claimed or {}) do
			parts[i + 1] = c and 1 or 0
		end
		return table.concat(parts, "|")
	end
	if modalOpen == "Settings" then
		return "settings" -- csak nyelvváltáskor épül újra (csúszkázás közben nem)
	end
	return ""
end

function UI.Refresh(force: boolean?)
	if not modalOpen or not state then
		return
	end
	local sig = signature(state)
	if force or sig ~= modalSig then
		modalSig = sig
		local scroll = modalBody.CanvasPosition
		renderers[modalOpen](state)
		modalBody.CanvasPosition = scroll
	end
end

-- Popups ----------------------------------------------------------------------------------------------------------------
local popupQueue = {}
local popupBusy = false

local function showPopup(title: string, body: string, color: Color3, buttons)
	popupBusy = true
	local shade = new("Frame", { Parent = gui, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, Size = UDim2.fromScale(1, 1), ZIndex = 40 })
	local n = #(buttons or { 1 })
	local w = n >= 3 and (isSmall() and 380 or 600) or (isSmall() and 340 or 440)
	local bw = n >= 3 and math.floor((w - 24 - 20) / 3) or 170
	local f = panel({ Parent = shade, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, 250), Color = C.Bg, StrokeColor = OUTLINE, StrokeTh = 4, Z = 41 })
	local sc = new("UIScale", { Parent = f, Scale = 0.6 })
	TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	label({ Parent = f, Text = title, Font = HEAD, Color = color, Size = UDim2.new(1, -24, 0, 48), Position = UDim2.fromOffset(12, 12), AlignX = Enum.TextXAlignment.Center, Stroke = true, Z = 42 })
	label({ Parent = f, Text = body, Font = BODY, Size = UDim2.new(1, -32, 0, 100), Position = UDim2.fromOffset(16, 64), AlignX = Enum.TextXAlignment.Center, Z = 42, MaxText = 22, Rich = true })
	local row = new("Frame", { Parent = f, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(1, -24, 0, 52), ZIndex = 42 })
	new("UIListLayout", { Parent = row, FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 10) })
	local function close()
		shade:Destroy()
		popupBusy = false
		if #popupQueue > 0 then
			local nxt = table.remove(popupQueue, 1)
			showPopup(table.unpack(nxt))
		end
	end
	for _, b in ipairs(buttons or { { "OK", C.Primary } }) do
		button({ Parent = row, Text = b[1], Color = b[2], Size = UDim2.fromOffset(bw, 50), MaxText = n >= 3 and 20 or 26, Z = 43, OnClick = function()
			if b[3] then
				b[3]()
			end
			close()
		end })
	end
end

-- Fizetős véletlen tárgy esélyei (Roblox-szabály: vásárlás előtt látszódjon). A szerver számolja (Quotes[id].Odds).
showOdds = function(e)
	local q = state and state.Quotes and state.Quotes[e.Id]
	local odds = q and q.Odds
	if not odds then
		return
	end
	local shade = new("Frame", { Parent = gui, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, Size = UDim2.fromScale(1, 1), ZIndex = 50 })
	local w, h = isSmall() and 360 or 460, isSmall() and 330 or 440
	local f = panel({ Parent = shade, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), Color = C.Bg, StrokeColor = OUTLINE, StrokeTh = 4, Z = 51 })
	label({ Parent = f, Text = e.Name .. " - Odds", Font = HEAD, Color = C.Gold, Size = UDim2.new(1, -24, 0, 40), Position = UDim2.fromOffset(12, 10), AlignX = Enum.TextXAlignment.Center, Stroke = true, Z = 52 })
	local row = e.Eggs[1]
	label({ Parent = f, Text = ("Each ornament (%dx, %s size) hatches into one of these pets:"):format(row.Count or 1, row.Size or "Regular"), Font = BODY2, Color = C.Muted, Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 50), AlignX = Enum.TextXAlignment.Center, Z = 52, MaxText = 16 })
	local list = new("ScrollingFrame", { Parent = f, BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 78), Size = UDim2.new(1, -32, 1, -150), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ZIndex = 52, BorderSizePixel = 0 })
	new("UIListLayout", { Parent = list, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder })
	local function line(order, left, right, color)
		local r = new("Frame", { Parent = list, BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 24), LayoutOrder = order, ZIndex = 52 })
		label({ Parent = r, Text = left, Font = BODY, Color = color or C.Text, Size = UDim2.new(0.72, 0, 1, 0), Z = 53, MaxText = 18, Rich = true })
		label({ Parent = r, Text = right, Font = HEAD, Color = C.Text, Size = UDim2.new(0.28, 0, 1, 0), Position = UDim2.fromScale(0.72, 0), AlignX = Enum.TextXAlignment.Right, Z = 53, MaxText = 18 })
	end
	local function pct(x)
		return x >= 1 and ("%.1f%%"):format(x) or ("%.2f%%"):format(x)
	end
	for i, o in ipairs(odds) do
		local pet = Data.Pet[o.Pet]
		line(i, pet and ("%s  <font size='13'>(%s)</font>"):format(pet.Name, pet.Rarity) or o.Pet, pct(o.Pct), pet and Data.RarityColor(pet.Rarity))
	end
	line(100, "<b>Mutation chance</b>", "", C.Gold)
	local tot = 0
	for _, m in ipairs(Config.Mutations) do
		tot += m.Weight
	end
	for i, m in ipairs(Config.Mutations) do
		line(100 + i, m.Name, pct(m.Weight / tot * 100))
	end
	local btns = new("Frame", { Parent = f, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -24, 0, 52), ZIndex = 52 })
	new("UIListLayout", { Parent = btns, FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 10) })
	if not q.Blocked then
		button({ Parent = btns, Text = ("Buy  R$ %d"):format(e.SuggestedRobux), Color = Color3.fromRGB(40, 160, 90), Size = UDim2.fromOffset(170, 50), Z = 53, OnClick = function()
			shade:Destroy()
			send("Product", { Id = e.Id })
		end })
	end
	button({ Parent = btns, Text = "Close", Color = Color3.fromRGB(90, 100, 130), Size = UDim2.fromOffset(170, 50), Z = 53, OnClick = function()
		shade:Destroy()
	end })
end
UI.ShowOdds = showOdds

function UI.ShowPopup(title, body, color, buttons)
	if popupBusy then
		table.insert(popupQueue, { title, body, color, buttons })
		return
	end
	showPopup(title, body, color, buttons)
end

function UI.Popup(d)
	local k = d.Kind
	if k == "Hatched" then
		local pet = Data.Pet[d.PetId]
		local mut = d.MutationId ~= "Plain" and (d.MutationId .. " ") or ""
		local size = d.SizeId ~= "Regular" and (d.SizeId .. " ") or ""
		UI.PlaySound("Level")
		UI.ShowPopup(d.New and "NEW PET!" or "Ornament Opened!", ("<b>%s%s%s</b>\n%s • $%s/s base"):format(size, mut, pet.Name, pet.Rarity, Format.Money(pet.IncomePerSecond)), Data.RarityColor(pet.Rarity))
	elseif k == "BossReward" then
		UI.ShowPopup((d.Name or "Krampus") .. " defeated!", ("Damage: %d\n+$%s\nReward egg: %s"):format(d.Damage, Format.Money(d.Cash), d.Egg and Data.Egg[d.Egg].Name or "-"), C.Gold)
	elseif k == "Rivalry" then
		UI.ShowPopup("Neighbor Rivalry!", ("You vs <b>%s</b>!\nDeliver more eggs in %d seconds.\nNest egg +1 • Stolen egg +2"):format(d.Rival, d.Seconds), Color3.fromRGB(255, 120, 140), { { "Let's go!", C.Danger } })
	elseif k == "RivalryEnd" then
		local t = d.Result == "Win" and "You won the Rivalry!" or (d.Result == "Tie" and "It's a tie!" or "Rival won this time")
		UI.ShowPopup(t, d.Result == "Win" and ("+$%d and a bonus ornament!"):format(d.Cash) or (d.Cash > 0 and ("+$%d for joining in!"):format(d.Cash) or "Better luck next time!"), C.Gold)
	elseif k == "IndexReward" then
		local b = Config.Biomes[d.Biome]
		UI.ShowPopup("Collection complete!", ("<b>%s</b> fully collected!\n\nReward: a Giant Aurora ornament\nPet income bonus: <b>+%d%%</b> forever"):format(b and b.Name or "", d.Bonus or 0), C.Gold, { { "Awesome!", C.Primary } })
	elseif k == "Wipe" then
		local body = "Everyone starts fresh with a new, tougher economy: pets earn more, treadmills give more Speed, guards run faster."
		if d.Cash > 0 then
			body ..= ("\n\nThanks for playing early! Your gift:\n<b>+$%s  •  %d bonus ornaments  •  %d min x2 training</b>"):format(Format.Money(d.Cash), d.Eggs, d.Minutes)
		end
		UI.ShowPopup("Big update – fresh start!", body, C.Gold, { { "Let's go!", C.Primary } })
	elseif k == "Welcome" then
		UI.ShowPopup("Welcome to Steal The XMas!", "Train your <b>Speed</b> on treadmills, run into the wild biomes, steal Christmas ornaments and bring them home to hatch pets that earn Cash!", C.Gold, { { "Let's play!", C.Primary } })
	elseif k == "TutorialDone" then
		UI.ShowPopup("Tutorial complete!", ("+$%d bonus\nNow train harder to unlock faster biomes!"):format(d.Cash), C.Focus)
	elseif k == "PenFull" then
		UI.ShowPopup("Pen full!", "Buy a new slot in the Shop or sell a pet in My Pen.", C.Gold, { { "Shop", C.Primary, function()
			shopTab = "Base"
			UI.Open("Shop")
		end }, { "My Pen", Color3.fromRGB(70, 120, 190), function()
			UI.Open("Pen")
		end } })
	elseif k == "Rebirth" then
		UI.ShowPopup("REBIRTH " .. d.Count .. "!", "Income +10% and training +25% for each rebirth. Keep going!", C.Gold)
	elseif k == "RaidAlert" then
		UI.PlaySound("Bad")
		if d.Offer and not popupBusy then
			local a, b2 = Data.Product.ShieldSmall, Data.Product.ShieldLarge
			UI.ShowPopup("Raid!", "Someone is stealing your ornament – bonk them!\nA <b>Snow Shield</b> keeps your pen safe from thieves.", C.Danger, {
				{ ("15 min  R$ %d"):format(a.SuggestedRobux), Color3.fromRGB(40, 160, 90), function()
					send("Product", { Id = "ShieldSmall" })
				end },
				{ ("2 hours  R$ %d"):format(b2.SuggestedRobux), Color3.fromRGB(40, 160, 90), function()
					send("Product", { Id = "ShieldLarge" })
				end },
				{ "Not now", Color3.fromRGB(90, 100, 130) },
			})
		end
	elseif k == "StarterOffer" then
		local e = Data.Product[d.Id]
		if e then
			local btns = {
				{ ("Get it  R$ %d"):format(e.SuggestedRobux), Color3.fromRGB(40, 160, 90), function()
					send("Product", { Id = d.Id })
				end },
				{ "Not now", Color3.fromRGB(90, 100, 130) },
			}
			if e.RandomItems then
				table.insert(btns, 2, { "Odds", Color3.fromRGB(70, 120, 190), function()
					showOdds(e)
				end })
			end
			UI.ShowPopup(e.Name .. (e.Badge and ("  (" .. e.Badge .. ")") or ""), e.Description, C.Gold, btns)
		end
	elseif k == "CaughtOffer" then
		local body = d.Gap > 0 and ("You were too slow with this ornament.\nAbout <b>+%s Speed</b> would outrun this guard."):format(Format.Money(d.Gap))
			or "So close! More Speed helps you escape faster."
		local btns = {
			{ ("+%s Speed  R$ %d"):format(Format.Money(d.Gain), d.Robux), Color3.fromRGB(40, 160, 90), function()
				send("Product", { Id = d.Id })
			end },
		}
		if d.AltId == "SecondChance" then
			table.insert(btns, { ("Second Chance  R$ %d"):format(d.AltRobux or 0), Color3.fromRGB(200, 120, 40), function()
				send("Product", { Id = d.AltId })
			end })
		elseif d.AltId and d.AltGain then
			table.insert(btns, { ("+%s Speed  R$ %d"):format(Format.Money(d.AltGain), d.AltRobux or 0), Color3.fromRGB(60, 140, 110), function()
				send("Product", { Id = d.AltId })
			end })
		end
		table.insert(btns, { "Train", Color3.fromRGB(70, 120, 190) })
		UI.ShowPopup("Caught!", body, C.Danger, btns)
	elseif k == "Product" then
		local e = Data.Product[d.Id]
		if e and not UI.IsOpen() and not popupBusy then
			UI.ShowPopup(e.Name, e.Description .. "\n(R$ " .. e.SuggestedRobux .. ")", C.Gold, { { "Get it", Color3.fromRGB(40, 160, 90), function()
				send("Product", { Id = d.Id })
			end }, { "Not now", Color3.fromRGB(90, 100, 130) } })
		end
	end
end

-- State updates ---------------------------------------------------------------------------------------------------
function UI.SetState(s)
	state = s
	refs.Cash.Text = "$" .. Format.Money(s.Cash)
	local fm = s.Daily and s.Daily.FriendMult or 1
	refs.Income.Text = ("+$%s/s  •  $%s ready"):format(Format.Rate(s.Income), Format.Money(s.Uncollected)) .. (fm > 1 and ("  •  Friends +%d%%"):format(math.floor((fm - 1) * 100 + 0.5)) or "")
	local rate = s.TrainRate or 0
	local frac = math.abs(rate - math.floor(rate + 0.5)) > 0.001
	refs.Speed.Text = Format.Stable(s.Speed, frac and 1 or 0)
	refs.Rate.Text = player:GetAttribute("Training") and ("+" .. (frac and string.format("%.1f", rate) or Format.Stable(rate, 0)) .. "/s") or ""
	refs.Rebirth.Text = s.Rebirths > 0 and ("Rebirth %d/%d"):format(s.Rebirths, Config.Rebirth.Max) or ""
	local rq = s.RebirthReq
	refs.RebirthReady.Visible = rq ~= nil and rq.Ok == true and modalOpen ~= "Rebirth"
	if rq and rq.Ok then
		refs.RebirthReadyText.Text = ("REBIRTH %d READY!"):format(rq.Number)
	end
	-- jelvények: kelő tojások száma, megvehető fejlesztés
	local eggs = #s.Eggs
	refs.PenBadge.Visible = eggs > 0
	refs.PenBadgeText.Text = tostring(eggs)
	local D = s.Daily or {}
	refs.WheelBadge.Visible = D.CanSpin == true
	refs.GiftBadge.Visible = (D.Ready or 0) > 0
	refs.GiftBadgeText.Text = tostring(D.Ready or 0)
	if s.Settings and not refs.SettingsInit then
		refs.SettingsInit = true
		settingsLocal = { Music = s.Settings.Music, Sfx = s.Settings.Sfx, Lang = s.Settings.Lang, Guide = s.Settings.Guide ~= false }
		UI.SetVolumes(settingsLocal.Music, settingsLocal.Sfx)
		Lang.Set(settingsLocal.Lang or "en")
	end
	-- carry hint
	if s.Carrying then
		refs.Carry.Visible = true
		local cname = s.Carrying.PetId and Data.Pet[s.Carrying.PetId].Name or Data.Egg[s.Carrying.EggId].Name
		refs.CarryText.Text = "Carrying " .. cname .. " – run home!"
	else
		refs.Carry.Visible = false
	end
	refs.DropBtn.Visible = s.Carrying ~= nil
	-- bonk cooldown
	refs.BonkBtn.Caption.Text = s.BonkIn > 0.1 and ("Bonk " .. math.ceil(s.BonkIn) .. "s") or (UserInputService.KeyboardEnabled and "Bonk [F]" or "Bonk")
	UI.UpdateHotbar(s)
	-- lock
	if s.LockIn > 0 then
		refs.LockBtn.Caption.Text = "Lock " .. math.ceil(s.LockIn) .. "s"
	else
		refs.LockBtn.Caption.Text = UserInputService.KeyboardEnabled and "Lock [L]" or "Lock"
	end
	-- rivalry
	if s.Rival then
		refs.RivalPanel.Visible = true
		refs.RivalText.Text = ("You %d  vs  %d %s"):format(s.Rival.Score, s.Rival.OppScore, s.Rival.OppName)
	else
		refs.RivalPanel.Visible = false
	end
	UI.Refresh(false)
end

function UI.GetState()
	return state
end

-- per-frame-ish public info (called by main every 0.25s)
-- Boss-bejelentés: látványos kártya, elfogadás/elutasítás után kis oldalsó gomb, amivel újra előhozható ------------------
local RBui = require(Shared:WaitForChild("RecipeBuilder"))
local boss = { Open = false, State = nil, Card = nil }

local function bossPortrait(parent, size: UDim2, pos: UDim2, z: number, focus: number, zoomOut: number?)
	local vp = new("ViewportFrame", { Parent = parent, Name = "Portrait", BackgroundTransparency = 1, Size = size, Position = pos, ZIndex = z, Ambient = Color3.fromRGB(190, 170, 175), LightColor = Color3.fromRGB(255, 225, 200), LightDirection = Vector3.new(-0.6, -1, -0.8) })
	local ok, m = pcall(RBui.AIModel, "Krampus", 10)
	if not ok or not m then
		vp:Destroy()
		return icon(parent, ICON.Bonk, size, pos, z)
	end
	m:PivotTo(CFrame.new())
	m.Parent = vp
	local cf, sz = m:GetBoundingBox()
	local cam = new("Camera", { Parent = vp, FieldOfView = 32 })
	vp.CurrentCamera = cam
	-- focus=1: egész alak, kisebb: csak a fej környéke
	local target = cf.Position + Vector3.new(0, sz.Y * (0.5 - focus / 2), 0)
	-- a modell eleje -Z felé néz (mint a világban), ezért a kamera a -Z oldalról nézi, különben háttal látszana
	cam.CFrame = CFrame.lookAt(target + Vector3.new(0, sz.Y * 0.05, -sz.Y * focus * 1.75 * (zoomOut or 1)), target)
	return vp
end

local function bossClose()
	local card = boss.Card
	if not card or not boss.Open then
		return
	end
	boss.Open = false
	local btn = refs.BossSide
	local sc = card:FindFirstChildOfClass("UIScale")
	-- a kártya "berepül" az oldalsó gombba
	local uiScale = gui:FindFirstChildOfClass("UIScale")
	local k = uiScale and uiScale.Scale or 1
	local target = (btn.AbsolutePosition + btn.AbsoluteSize / 2 - card.Parent.AbsolutePosition) / k
	local tw = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(card, tw, { Position = UDim2.fromOffset(target.X, target.Y - 20) }):Play()
	TweenService:Create(sc, tw, { Scale = 0.08 }):Play()
	task.delay(0.36, function()
		if not boss.Open then
			card.Visible = false
		end
		local bsc = (refs.BossSideBtn or btn):FindFirstChildOfClass("UIScale")
		if bsc then
			bsc.Scale = 1.35
			TweenService:Create(bsc, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end)
end

local function bossOpen(loud: boolean)
	local card = boss.Card
	if not card then
		return
	end
	boss.Open = true
	card.Visible = true
	-- fentről úszik be, jobb felül (a gombsor mellett), nem a képernyő közepére
	card.Position = UDim2.new(1, -112, 0, -220)
	local sc = card:FindFirstChildOfClass("UIScale")
	sc.Scale = 0.85
	TweenService:Create(card, TweenInfo.new(0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.new(1, -112, 0, 10) }):Play()
	if loud then
		-- villanás + rázás + hang
		local flash = new("Frame", { Parent = gui, BackgroundColor3 = Color3.fromRGB(255, 60, 70), BackgroundTransparency = 0.75, Size = UDim2.new(1, 0, 1, 80), Position = UDim2.fromOffset(0, -40), ZIndex = 40 })
		TweenService:Create(flash, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
		game:GetService("Debris"):AddItem(flash, 0.8)
		UI.PlaySound("Boom")
		if UI.ShakeFn then
			UI.ShakeFn(0.25, 0.4)
		end
	end
end
UI.BossOpen = bossOpen

local function fightSplash()
	local l = label({ Parent = gui, Text = "FIGHT!", Font = HEAD, Color = Color3.fromRGB(255, 210, 80), Size = UDim2.fromOffset(600, 160), Anchor = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.38), AlignX = Enum.TextXAlignment.Center, Stroke = true, StrokeTh = 6, Z = 45 })
	local sc = new("UIScale", { Parent = l, Scale = 3 })
	l.TextTransparency = 1
	TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(l, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
	task.delay(1.3, function()
		TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		TweenService:Create(sc, TweenInfo.new(0.4), { Scale = 1.6 }):Play()
	end)
	game:GetService("Debris"):AddItem(l, 2)
	UI.PlaySound("Boom")
	if UI.ShakeFn then
		UI.ShakeFn(0.5, 0.8)
	end
end

local function buildBoss()
	-- kis oldalsó gomb (jobb oldali menü tetején), csak közelgő / zajló harcnál látszik
	local side = squareButton(gui, nil, Color3.fromRGB(205, 40, 60), 0, function()
		if boss.Open then
			bossClose()
		else
			bossOpen(false)
		end
	end)
	side.Name = "BossSide"
	-- a jobb oldali gombsor legtetején, saját helyen (a visszaszámláló alatta elfér, nem lóg rá a következő gombra)
	local slot = new("Frame", { Name = "BossSlot", BackgroundTransparency = 1, LayoutOrder = 0, Size = UDim2.fromOffset(78, 92), Visible = false })
	slot.Parent = gui:FindFirstChild("NavRight") or gui
	side.Parent = slot
	side.AnchorPoint = Vector2.new(0.5, 0)
	side.Position = UDim2.new(0.5, 0, 0, 0)
	side.Size = UDim2.fromOffset(78, 78)
	bossPortrait(side, UDim2.new(1, -10, 1, -16), UDim2.fromOffset(5, 3), 4, 0.5, 1.45)
	local pill = new("Frame", { Parent = side, BackgroundColor3 = Color3.fromRGB(30, 10, 20), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.fromOffset(70, 24), ZIndex = 6 }, { corner(12), stroke(Color3.fromRGB(255, 210, 80), 2, 0) })
	refs.BossSideText = label({ Parent = pill, Text = "", Font = HEAD, Color = Color3.fromRGB(255, 220, 120), Size = UDim2.new(1, -6, 1, -4), Position = UDim2.fromOffset(3, 2), AlignX = Enum.TextXAlignment.Center, Stroke = true, Z = 7 })
	local glow = side:FindFirstChildOfClass("UIStroke")
	if glow then
		glow.Color = Color3.fromRGB(255, 210, 80)
		TweenService:Create(glow, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Thickness = 6 }):Play()
	end
	refs.BossSide = slot
	refs.BossSideBtn = side

	-- nagy kártya
	local card = new("Frame", { Parent = gui, Name = "BossCard", BackgroundColor3 = Color3.fromRGB(120, 16, 34), Size = UDim2.fromOffset(400, 140), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -112, 0, 10), Visible = false, ZIndex = 30 }, { corner(18), stroke(Color3.fromRGB(255, 205, 80), 4, 0) })
	new("UIScale", { Parent = card })
	new("UIGradient", { Parent = card, Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 120, 120), Color3.fromRGB(110, 70, 90)) })
	-- átlós "veszély" csíkok felül
	local stripes = new("Frame", { Parent = card, BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, -36, 0, 10), Position = UDim2.fromOffset(18, 5), ZIndex = 31 })
	for i = 0, 24 do
		new("Frame", { Parent = stripes, BackgroundColor3 = i % 2 == 0 and Color3.fromRGB(255, 205, 80) or Color3.fromRGB(30, 10, 20), BorderSizePixel = 0, Size = UDim2.fromOffset(16, 44), Position = UDim2.fromOffset(i * 22 - 10, -14), Rotation = 35, ZIndex = 31 })
	end
	-- csillogó fénycsík (külön vágókeretben)
	local clip = new("Frame", { Parent = card, BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromScale(1, 1), ZIndex = 32 }, { corner(18) })
	local shine = new("Frame", { Parent = clip, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.84, BorderSizePixel = 0, Size = UDim2.new(0, 60, 1.6, 0), Position = UDim2.new(-0.2, 0, -0.3, 0), Rotation = 20, ZIndex = 33 })
	task.spawn(function()
		while card.Parent do
			if card.Visible then
				shine.Position = UDim2.new(-0.2, 0, -0.3, 0)
				TweenService:Create(shine, TweenInfo.new(0.9, Enum.EasingStyle.Quad), { Position = UDim2.new(1.1, 0, -0.3, 0) }):Play()
			end
			task.wait(2.4)
		end
	end)
	-- portré kilóg a kártyából
	-- a kereten belül marad (a kártya 236 magas, 5 px-es szegéllyel)
	bossPortrait(card, UDim2.new(0, 104, 1, -22), UDim2.fromOffset(10, 14), 34, 1, 1.5)
	local title = label({ Parent = card, Text = "KRAMPUS", Font = HEAD, Color = Color3.new(1, 1, 1), Size = UDim2.fromOffset(270, 38), Position = UDim2.fromOffset(122, 16), Stroke = true, StrokeTh = 3, Z = 35 })
	new("UIGradient", { Parent = title, Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 245, 170), Color3.fromRGB(255, 140, 40)) })
	task.spawn(function()
		while title.Parent do
			if card.Visible then
				TweenService:Create(title, TweenInfo.new(0.18), { Rotation = -3 }):Play()
				task.wait(0.18)
				TweenService:Create(title, TweenInfo.new(0.18), { Rotation = 3 }):Play()
				task.wait(0.18)
				TweenService:Create(title, TweenInfo.new(0.2), { Rotation = 0 }):Play()
			end
			task.wait(2)
		end
	end)
	refs.BossCardSub = label({ Parent = card, Text = "", Font = HEAD, Size = UDim2.fromOffset(270, 20), Position = UDim2.fromOffset(124, 54), Stroke = true, Z = 35 })
	refs.BossCardTime = label({ Parent = card, Text = "", Font = HEAD, Color = Color3.fromRGB(255, 240, 200), Size = UDim2.fromOffset(270, 24), Position = UDim2.fromOffset(124, 74), Stroke = true, StrokeTh = 2, Z = 35 })
	refs.BossCardJoin = iconButton({ Parent = card, Icon = ICON.Join, Text = "JOIN BATTLE", Color = Color3.fromRGB(70, 210, 80), Size = UDim2.fromOffset(160, 36), Position = UDim2.fromOffset(124, 100), MaxText = 18, Z = 36, OnClick = function()
		send("ArenaEnter")
		bossClose()
	end })
	refs.BossCardLater = button({ Parent = card, Text = "Later", Color = Color3.fromRGB(110, 120, 140), Size = UDim2.fromOffset(96, 36), Position = UDim2.fromOffset(294, 100), MaxText = 18, Z = 36, OnClick = bossClose })
	button({ Parent = card, Text = "X", Color = Color3.fromRGB(235, 60, 70), Size = UDim2.fromOffset(30, 30), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 6), Radius = 15, MaxText = 16, Z = 37, OnClick = bossClose })
	boss.Card = card

	-- miniboss-értesítés: a felső középső sávok listájában (így nem takar semmit)
	local mini = panel({ Parent = gui:FindFirstChild("Banners") or gui, Name = "MiniCall", Size = UDim2.fromOffset(330, 66), Color = Color3.fromRGB(150, 40, 200), Visible = false, Order = 4, Z = 20 })
	new("UIScale", { Parent = mini })
	icon(mini, ICON.Bonk, UDim2.fromOffset(50, 50), UDim2.fromOffset(8, 8), 21)
	refs.MiniCallTitle = label({ Parent = mini, Text = "", Font = HEAD, Color = Color3.fromRGB(255, 220, 120), Size = UDim2.new(1, -72, 0, 30), Position = UDim2.fromOffset(64, 4), Stroke = true, Z = 21 })
	refs.MiniCallBody = label({ Parent = mini, Text = "", Font = BODY, Size = UDim2.new(1, -72, 0, 24), Position = UDim2.fromOffset(64, 36), Stroke = true, Z = 21 })
	refs.MiniCall = mini
end

local miniSeq = 0
function UI.MiniBossCall(d)
	local mini = refs.MiniCall
	if not mini then
		return
	end
	-- V4: csak a jogosultak (elég rebirth) kapnak értesítést
	if d.Id and not Config.BossOpen(d.Id, player:GetAttribute("Rebirths") or 0) then
		return
	end
	miniSeq += 1
	local my = miniSeq
	refs.MiniCallTitle.Text = (d.Name or "Mini-boss"):upper() .. " AWAKENED!"
	refs.MiniCallBody.Text = "Lurking in " .. (d.Where or "the wilds")
	local sc = mini:FindFirstChildOfClass("UIScale")
	sc.Scale = 0.6
	mini.Visible = true
	TweenService:Create(sc, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	UI.PlaySound("Hit")
	task.delay(6, function()
		if my == miniSeq then
			mini.Visible = false
		end
	end)
end

-- UI.Tick-ből hívva
local function bossTick(pub: Instance, now: number)
	local bs = pub:GetAttribute("BossState")
	-- V4: Krampus R4-től; addig se kártya, se jelző
	if not Config.BossOpen("Krampus", player:GetAttribute("Rebirths") or 0) then
		bs = "Waiting"
	end
	local inArena = player:GetAttribute("InArena") == true
	if bs ~= boss.State then
		local prev = boss.State
		boss.State = bs
		if bs == "Soon" and prev ~= nil and not inArena then
			bossOpen(true)
		elseif bs == "Fight" and inArena then
			bossClose()
			fightSplash()
		elseif bs ~= "Soon" and bs ~= "Fight" then
			bossClose()
		end
	end
	local active = bs == "Soon" or bs == "Fight"
	refs.BossSide.Visible = active and not inArena
	if bs == "Soon" then
		local left = math.max(0, (pub:GetAttribute("BossNext") or now) - now)
		refs.BossSideText.Text = Format.Time(left)
		refs.BossCardSub.Text = "is coming to the arena!"
		refs.BossCardTime.Text = "Gates close in " .. Format.Time(left)
		refs.BossCardJoin.Visible = not inArena
		refs.BossCardLater.Visible = true
		boss.Card.Size = UDim2.fromOffset(400, 140)
	elseif bs == "Fight" then
		local hp, max = pub:GetAttribute("BossHP") or 0, pub:GetAttribute("BossMaxHP") or 1
		refs.BossSideText.Text = ("%d%%"):format(math.ceil(math.clamp(hp / max, 0, 1) * 100))
		refs.BossCardSub.Text = "BATTLE IN PROGRESS"
		refs.BossCardTime.Text = "Gates are sealed – catch the next one!"
		refs.BossCardJoin.Visible = false
		refs.BossCardLater.Visible = false
		boss.Card.Size = UDim2.fromOffset(400, 106) -- gombok nélkül alacsonyabb
	end
	if boss.Open and (not active or inArena) then
		bossClose()
	end
end

function UI.Tick(pub: Instance, now: number)
	local evName = pub:GetAttribute("EventName")
	if evName then
		refs.EventPanel.Visible = true
		local ends = pub:GetAttribute("EventEnds") or now
		refs.EventTitle.Text = evName .. "  " .. Format.Time(ends - now)
		refs.EventBody.Text = pub:GetAttribute("EventBody") or ""
	else
		refs.EventPanel.Visible = false
	end
	local dc = pub:GetAttribute("DoubleCashEnds")
	refs.DoublePanel.Visible = dc ~= nil
	if dc then
		refs.DoubleText.Text = "2x CASH  " .. Format.Time(dc - now)
	end
	local bs = pub:GetAttribute("BossState")
	bossTick(pub, now)
	-- felső HP-sáv csak az arénában harcolóknak
	if bs == "Fight" and player:GetAttribute("InArena") then
		local hp, max = pub:GetAttribute("BossHP") or 0, pub:GetAttribute("BossMaxHP") or 1
		refs.BossPanel.Visible = true
		refs.BossTitle.Text = "KRAMPUS"
		refs.BossInfo.Text = ("%s HP  •  %s"):format(Format.Money(hp), Format.Time((pub:GetAttribute("BossEnds") or now) - now))
		refs.BossBar.Visible = true
		refs.BossFill.Size = UDim2.fromScale(math.clamp(hp / max, 0, 1), 1)
		refs.BossJoin.Visible = false
	else
		refs.BossPanel.Visible = false
	end
	local nextAt = pub:GetAttribute("BossNext")
	local krOpen = Config.BossOpen("Krampus", player:GetAttribute("Rebirths") or 0)
	refs.Timer.Text = (krOpen and bs ~= "Fight" and bs ~= "Soon" and nextAt) and ("KRAMPUS in " .. Format.Time(nextAt - now)) or ""
	local inArena = player:GetAttribute("InArena") == true
	local inMini = player:GetAttribute("MiniZone") ~= nil
	refs.ThrowBtn.Visible = false -- a hotbar Blaster slotja váltja
	refs.BonkBtn.Visible = false -- a hotbar Bonk slotja váltja
	UI.UpdateHotbar()
	refs.LeaveBtn.Visible = inArena
	-- lock button only inside own lodge
	refs.LockBtn.Visible = UI.InOwnPlot and UI.InOwnPlot() or false
end

function UI.SetHint(text: string?)
	refs.Hint.Visible = text ~= nil
	if text then
		refs.HintText.Text = text
	end
end

function UI.Init(sendFn)
	send = sendFn
	gui = new("ScreenGui", { Name = "STXv2UI", ResetOnSpawn = false, IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui") })
	local scale = new("UIScale", { Parent = gui })
	ItemPreview.Init(gui)
	local function rescale()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local v = cam.ViewportSize
		local k = math.min(v.X / Config.UI.ReferenceResolution[1], v.Y / Config.UI.ReferenceResolution[2])
		scale.Scale = math.clamp(k, Config.UI.MinScale - 0.15, Config.UI.MaxScale)
	end
	rescale()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	-- beépített játékoslista ki (a chat marad); a CoreGui induláskor még hibázhat, ezért pár próbálkozás
	task.spawn(function()
		for _ = 1, 10 do
			if pcall(game:GetService("StarterGui").SetCoreGuiEnabled, game:GetService("StarterGui"), Enum.CoreGuiType.PlayerList, false) then
				return
			end
			task.wait(1)
		end
	end)
	buildHUD()
	buildBanners()
	buildActions()
	buildHotbar()
	buildNav()
	buildFeedback()
	UI.BuildAdButton()
	buildBoss()
	buildHint()
	buildToasts()
	buildModal()
	UI.Gui = gui
	-- csak Studióban: panelek nyitása teszteléshez (MCP / parancssor)
	if game:GetService("RunService"):IsStudio() then
		local dbg = new("BindableFunction", { Name = "STXDebugUI", Parent = gui })
		dbg.OnInvoke = function(cmd, arg)
			if cmd == "Open" then
				UI.Open(arg)
			elseif cmd == "Close" then
				UI.Close()
			elseif cmd == "Lang" then
				Lang.Set(arg)
			end
			return true
		end
	end
	-- nyelv: minden kiírt szöveg automatikus fordítása (UI + a világ feliratai)
	Lang.Bind(player:WaitForChild("PlayerGui"))
	task.spawn(function()
		local w = workspace:WaitForChild("STXv2World", 60)
		if w then
			Lang.Bind(w)
		end
	end)
end

return UI
