--!strict
-- ItemPreview: kis előnézeti kép minden vehető / megszerezhető tárgyhoz (forgó 3D modell, animált csík,
-- vagy ikon). Rákattintva nagyított ablak nyílik, amiben a tárgy lassan forog (egérrel / ujjal forgatható).
--
-- Használat:
--   ItemPreview.Init(screenGui)
--   ItemPreview.Thumb(parent, spec, size, pos, z) -> TextButton
-- spec = { Kind = "Pet"|"Egg"|"Gear"|"Trail"|"Model"|"Recipe"|"Image", Id = ..., Def = ..., Title = "...", Sub = "...",
--          Recipe = {...} (Kind="Recipe"), Build = function(): Model (Kind="Model"), Image = "rbxassetid://..." (Kind="Image"),
--          Color = Color3 (keret színe) }

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("STXv2")
local RB = require(Shared:WaitForChild("RecipeBuilder")) :: any
local Data = require(Shared:WaitForChild("Data")) :: any
local Ornament = require(Shared:WaitForChild("Ornament")) :: any
local PetLooks = require(Shared:WaitForChild("PetLooks")) :: any

local ItemPreview = {}

local OUTLINE = Color3.fromRGB(16, 24, 48)
local HEAD = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
local BODY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)

local gui: ScreenGui? = nil
local overlay: Frame? = nil

-- forgó nézetek (gyenge kulcsú: ha a nézet megsemmisül, kiesik)
type Spin = { Cam: Camera, Center: Vector3, Dist: number, Pitch: number, Yaw: number, Speed: number, Drag: boolean? }
local spins: { [ViewportFrame]: Spin } = setmetatable({}, { __mode = "k" }) :: any

local function new(class: string, props: { [string]: any }, children: { Instance }?): any
	local o = Instance.new(class)
	for k, v in pairs(props) do
		if k ~= "Parent" then
			(o :: any)[k] = v
		end
	end
	if children then
		for _, c in ipairs(children) do
			c.Parent = o
		end
	end
	if props.Parent then
		o.Parent = props.Parent
	end
	return o
end

local function corner(r: number): UICorner
	return new("UICorner", { CornerRadius = UDim.new(0, r) })
end

local function stroke(c: Color3, t: number): UIStroke
	return new("UIStroke", { Color = c, Thickness = t, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

-- Modell-építők ----------------------------------------------------------------------------------------------
local function petModel(def): Model?
	if not def then
		return nil
	end
	local m = RB.Get(def.Model or def.Id, def.Recipe, 5, 1)
	pcall(PetLooks.Decorate, m, def)
	return m
end

local function eggModel(def): Model?
	if not def or not def.Recipe then
		return nil
	end
	return RB.Build(Ornament.Recipe(def.Recipe, def.Id), def.Id, 1)
end

local function gearModel(def): Model
	local ai = def and RB.AIModel(def.Id) -- Blender-modell (design/weapons_v3), ha be van importálva
	if ai then
		return ai
	end
	if def and def.Parts then
		return RB.Build(def.Parts, def.Id)
	end
	local model = Instance.new("Model")
	local col = def and def.Color or { 240, 248, 255 }
	local b = Instance.new("Part")
	b.Shape = Enum.PartType.Ball
	b.Size = Vector3.new(2, 2, 2)
	b.Color = Color3.fromRGB(col[1], col[2], col[3])
	b.Material = Enum.Material.SmoothPlastic
	b.Anchored = true
	b.Parent = model
	if def and def.Slot == "Special" then
		local bow = Instance.new("Part")
		bow.Size = Vector3.new(1.2, 0.4, 0.4)
		bow.Color = Color3.fromRGB(230, 50, 60)
		bow.Anchored = true
		bow.CFrame = CFrame.new(0, 1, 0)
		bow.Parent = model
	end
	return model
end

local function buildModel(spec): Model?
	local ok, m = pcall(function()
		if spec.Kind == "Pet" then
			return petModel(spec.Def or Data.Pet[spec.Id])
		elseif spec.Kind == "Egg" then
			return eggModel(spec.Def or Data.Egg[spec.Id])
		elseif spec.Kind == "Gear" then
			return gearModel(spec.Def)
		elseif spec.Kind == "Recipe" and spec.Recipe then
			return RB.Get(spec.AI, spec.Recipe, spec.Height, 1)
		elseif spec.Kind == "Model" and spec.Build then
			return spec.Build()
		end
		return nil
	end)
	if ok and m then
		return m
	end
	return nil
end

-- 3D nézet: a modellt a ViewportFrame-be teszi, kamerát állít, és felveszi a forgók közé
local function modelView(parent: GuiObject, spec, z: number, big: boolean): ViewportFrame?
	local m = buildModel(spec)
	if not m then
		return nil
	end
	local vp = new("ViewportFrame", {
		Parent = parent,
		Name = "View",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z,
		Ambient = Color3.fromRGB(205, 205, 215),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-1, -1, -0.6),
	})
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	m.Parent = vp
	if spec.Silhouette then
		-- még nem megszerzett tárgy: csak sötét sziluett látszik
		vp.ImageColor3 = Color3.new(0, 0, 0)
		vp.ImageTransparency = 0.2
	end
	local cf, sz = m:GetBoundingBox()
	local cam = new("Camera", { Parent = vp, FieldOfView = 32 })
	vp.CurrentCamera = cam
	local r = math.max(sz.X, sz.Y, sz.Z) * 0.62 + sz.Magnitude * 0.12
	local dist = r / math.tan(math.rad(cam.FieldOfView / 2)) * (big and 1.02 or 0.92) * (spec.Kind == "Gear" and 0.8 or 1) -- a hosszú, vékony fegyverek amúgy kicsik lennének
	-- a modellek eleje -Z felé néz: a kamera a -Z oldalról indul
	local sp: Spin = { Cam = cam, Center = cf.Position, Dist = dist, Pitch = math.rad(18), Yaw = math.rad(spec.Yaw or 200), Speed = big and 0.55 or 0.8 }
	spins[vp] = sp
	return vp
end

local function placeCam(sp: Spin)
	local off = Vector3.new(math.sin(sp.Yaw) * math.cos(sp.Pitch), math.sin(sp.Pitch), math.cos(sp.Yaw) * math.cos(sp.Pitch)) * sp.Dist
	sp.Cam.CFrame = CFrame.lookAt(sp.Center + off, sp.Center)
end

RunService.RenderStepped:Connect(function(dt)
	for vp, sp in pairs(spins) do
		if vp.Parent and vp.Visible then
			if not sp.Drag then
				sp.Yaw += dt * sp.Speed
			end
			placeCam(sp)
		end
	end
end)

-- csík-előnézet (TrailPreview, ha a modul már elkészült; különben animált gradiens)
local function trailView(parent: GuiObject, id: string, z: number, big: boolean): GuiObject?
	local mod = script.Parent:FindFirstChild("TrailPreview")
	if mod then
		local ok, TP = pcall(require, mod)
		if ok and TP and TP.Build then
			local ok2, f = pcall(TP.Build, parent, id, big)
			if ok2 and f then
				for _, d in ipairs(f:GetDescendants()) do
					if d:IsA("GuiObject") then
						d.ZIndex = math.max(d.ZIndex, z)
					end
				end
				if f:IsA("GuiObject") then
					f.ZIndex = math.max(f.ZIndex, z)
				end
				return f
			end
		end
	end
	local okC, TC = pcall(require, Shared:WaitForChild("TrailConfig"))
	local def = okC and TC.ById and TC.ById[id]
	if not def and okC and TC.List then
		for _, t in ipairs(TC.List) do
			if t.Id == id then
				def = t
			end
		end
	end
	local f = new("Frame", { Parent = parent, Name = "View", BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.32), ZIndex = z }, { corner(12) })
	if def and def.Glow and okC and TC.Seq then
		local gr = new("UIGradient", { Parent = f, Color = TC.Seq(def.Glow) })
		TweenService:Create(gr, TweenInfo.new(1.6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Offset = Vector2.new(1, 0) }):Play()
	end
	return f
end

local function fill(holder: GuiObject, spec, z: number, big: boolean)
	if spec.Kind == "Trail" then
		trailView(holder, spec.Id, z, big)
		return
	end
	if spec.Kind == "Image" or not modelView(holder, spec, z, big) then
		if spec.Image then
			new("ImageLabel", { Parent = holder, Name = "View", BackgroundTransparency = 1, Image = spec.Image, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), ZIndex = z })
		else
			local t = new("TextLabel", { Parent = holder, Name = "View", BackgroundTransparency = 1, Text = "?", FontFace = HEAD, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), ZIndex = z })
			t:SetAttribute("NoTranslate", true)
		end
	end
end

-- Nagyított nézet ----------------------------------------------------------------------------------------------
function ItemPreview.Close()
	if overlay then
		local o = overlay
		overlay = nil
		o:Destroy()
	end
end

function ItemPreview.Open(spec)
	ItemPreview.Close()
	if not gui then
		return
	end
	local accent = spec.Color or Color3.fromRGB(255, 212, 90)
	local ov = new("TextButton", { Parent = gui, Name = "ItemPreview", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(4, 4), ZIndex = 200 })
	-- (4x méret: a ScreenGui UIScale-je kicsinyíthet, a sötétítés így is az egész képernyőt fedi)
	overlay = ov
	ov.Activated:Connect(ItemPreview.Close)
	local panel = new("TextButton", { Parent = ov, Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromRGB(38, 62, 118), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(460, 500), ZIndex = 201 }, { corner(24), stroke(OUTLINE, 4) })
	new("UISizeConstraint", { Parent = panel, MaxSize = Vector2.new(460, 500) })
	new("UIAspectRatioConstraint", { Parent = panel, AspectRatio = 460 / 500 })
	new("UIGradient", { Parent = panel, Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(165, 175, 200)) })
	local sc = new("UIScale", { Parent = panel, Scale = 0.6 })
	TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	-- kép-doboz
	local box = new("Frame", { Parent = panel, Name = "Stage", BackgroundColor3 = Color3.fromRGB(18, 30, 60), Position = UDim2.new(0, 18, 0, 64), Size = UDim2.new(1, -36, 0.66, 0), ZIndex = 202, ClipsDescendants = true }, { corner(18), stroke(accent, 3) })
	new("UIGradient", { Parent = box, Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(70, 100, 170), Color3.fromRGB(20, 30, 60)) })
	fill(box, spec, 203, true)
	-- forgatás húzással
	local vp = box:FindFirstChild("View")
	local sp = vp and vp:IsA("ViewportFrame") and spins[vp] or nil
	if sp then
		local last: Vector3? = nil
		-- saját, átlátszó húzó-gomb a kép fölött: a sima Frame a panel-gomb alatt nem kap biztosan egér-eseményt
		local grab = new("TextButton", { Parent = box, Name = "DragArea", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 206 })
		grab.InputBegan:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
				sp.Drag = true
				last = io.Position
			end
		end)
		local c1 = UserInputService.InputChanged:Connect(function(io)
			if sp.Drag and last and (io.UserInputType == Enum.UserInputType.MouseMovement or io.UserInputType == Enum.UserInputType.Touch) then
				local d = io.Position - last
				last = io.Position
				sp.Yaw -= d.X * 0.012
				sp.Pitch = math.clamp(sp.Pitch + d.Y * 0.008, math.rad(-10), math.rad(70))
			end
		end)
		local c2 = UserInputService.InputEnded:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
				sp.Drag = false
				last = nil
			end
		end)
		ov.Destroying:Connect(function()
			c1:Disconnect()
			c2:Disconnect()
		end)
		local hint = new("TextLabel", { Parent = box, BackgroundTransparency = 1, Text = "Drag to rotate", FontFace = BODY, TextColor3 = Color3.fromRGB(200, 215, 240), TextScaled = true, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(0.6, 0, 0, 16), ZIndex = 204 })
		hint.TextTransparency = 0.25
	end
	-- cím + leírás
	new("TextLabel", { Parent = panel, BackgroundTransparency = 1, Text = spec.Title or "", FontFace = HEAD, TextColor3 = accent, TextScaled = true, Position = UDim2.fromOffset(20, 14), Size = UDim2.new(1, -90, 0, 40), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 202 }, {
		new("UIStroke", { Color = OUTLINE, Thickness = 2.5 }),
	})
	if spec.Sub and spec.Sub ~= "" then
		local sub = new("TextLabel", { Parent = panel, BackgroundTransparency = 1, Text = spec.Sub, RichText = true, FontFace = BODY, TextColor3 = Color3.fromRGB(235, 240, 255), TextSize = 17, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.new(0, 20, 0.66, 76), Size = UDim2.new(1, -40, 0.34, -90), ZIndex = 202 }, {
			new("UIStroke", { Color = OUTLINE, Thickness = 1.5 }),
		})
		sub.TextScaled = false
	end
	local x = new("TextButton", { Parent = panel, Text = "X", FontFace = HEAD, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = Color3.fromRGB(225, 60, 70), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(46, 46), ZIndex = 203 }, { corner(12), stroke(OUTLINE, 3) })
	x:SetAttribute("NoTranslate", true)
	x.Activated:Connect(ItemPreview.Close)
end

-- Kis előnézet egy kártyán ---------------------------------------------------------------------------------
function ItemPreview.Thumb(parent: GuiObject, spec, size: UDim2, pos: UDim2, z: number, anchor: Vector2?): TextButton
	local accent = spec.Color or Color3.fromRGB(120, 170, 255)
	local b = new("TextButton", { Parent = parent, Name = "Preview", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromRGB(26, 42, 80), Size = size, Position = pos, AnchorPoint = anchor or Vector2.zero, ZIndex = z, ClipsDescendants = true }, { corner(12), stroke(accent, 2.5) })
	new("UIGradient", { Parent = b, Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(80, 110, 180), Color3.fromRGB(24, 36, 70)) })
	fill(b, spec, z + 1, false)
	-- nagyító jel a sarokban
	local mag = new("TextLabel", { Parent = b, BackgroundColor3 = Color3.fromRGB(255, 212, 90), Text = "+", FontFace = HEAD, TextScaled = true, TextColor3 = OUTLINE, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -3, 1, -3), Size = UDim2.fromOffset(16, 16), ZIndex = z + 3 }, { corner(8) })
	mag:SetAttribute("NoTranslate", true)
	local sc = new("UIScale", { Parent = b })
	b.MouseEnter:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.1), { Scale = 1.08 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.1), { Scale = 1 }):Play()
	end)
	b.Activated:Connect(function()
		ItemPreview.Open(spec)
	end)
	return b
end

function ItemPreview.Init(screenGui: ScreenGui)
	gui = screenGui
end

return ItemPreview
