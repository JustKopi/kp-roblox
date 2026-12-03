--!nonstrict
-- Steal The XMas v2 – builds models from GameConfig primitive recipes, or uses an
-- AI-generated model from ReplicatedStorage.Models.<Id> when one exists (see design/MODEL_REGISTRY.md).
-- Every returned Model has an invisible "Root" PrimaryPart whose pivot sits at ground level, facing -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RB = {}

local function rgb(t)
	return Color3.fromRGB(t[1], t[2], t[3])
end
RB.RGB = rgb

local function v3(t)
	return Vector3.new(t[1], t[2], t[3])
end
RB.V3 = v3

function RB.MakePart(r, scale: number?)
	local s = scale or 1
	local p: BasePart
	if r.Shape == "WedgePart" then
		p = Instance.new("WedgePart")
	else
		local part = Instance.new("Part")
		part.Shape = Enum.PartType[r.Shape] or Enum.PartType.Block
		p = part
	end
	p.Name = r.Name
	p.Size = v3(r.Size) * s
	p.Color = rgb(r.RGB)
	p.Material = Enum.Material[r.Material] or Enum.Material.SmoothPlastic
	p.Transparency = r.Transparency or 0
	p.CanCollide = r.CanCollide == true
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local function recipeCFrame(r, s)
	local o = r.Offset or { 0, 0, 0 }
	local rot = r.Rotation or { 0, 0, 0 }
	return CFrame.new(o[1] * s, o[2] * s, o[3] * s)
		* CFrame.fromOrientation(math.rad(rot[1]), math.rad(rot[2]), math.rad(rot[3]))
end

local function newRoot()
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Anchored = true
	root.CFrame = CFrame.new()
	return root
end

-- Builds a model from a recipe list. Pivot = origin (ground centre).
function RB.Build(recipe, name: string?, scale: number?)
	local s = scale or 1
	local model = Instance.new("Model")
	model.Name = name or "Model"
	local root = newRoot()
	root.Parent = model
	model.PrimaryPart = root
	for _, r in ipairs(recipe or {}) do
		local p = RB.MakePart(r, s)
		p.CFrame = recipeCFrame(r, s)
		p.Parent = model
	end
	return model
end

-- Builds world-space recipe parts (Offset = world position) directly into a parent.
-- Part.Size tengelyenként max 2048: a hosszabb (tengelyirányú) elemeket darabokra vágjuk
local MAX_LEN = 2000
local function splitRecipe(r)
	local size, off = r.Size or { 4, 4, 4 }, r.Offset or { 0, 0, 0 }
	for axis = 1, 3 do
		if (size[axis] or 0) > MAX_LEN then
			local n = math.ceil(size[axis] / MAX_LEN)
			local len = size[axis] / n
			local out = {}
			for i = 1, n do
				local c = table.clone(r)
				c.Size = table.clone(size)
				c.Size[axis] = len
				c.Offset = table.clone(off)
				c.Offset[axis] = off[axis] - size[axis] / 2 + (i - 0.5) * len
				for _, sub in ipairs(splitRecipe(c)) do
					table.insert(out, sub)
				end
			end
			return out
		end
	end
	return { r }
end

function RB.BuildWorld(recipe, parent: Instance)
	for _, r0 in ipairs(recipe or {}) do
		for _, r in ipairs(splitRecipe(r0)) do
			local p = RB.MakePart(r, 1)
			p.CFrame = recipeCFrame(r, 1)
			p.Parent = parent
		end
	end
end

-- Returns a clone of an AI model normalised to a ground-level pivot, or nil.
function RB.AIModel(id: string, targetHeight: number?)
	local folder = ReplicatedStorage:FindFirstChild("Models")
	local src = folder and folder:FindFirstChild(id)
	if not src then
		return nil
	end
	local inner = src:Clone()
	for _, d in ipairs(inner:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
		end
	end
	local yaw = src:GetAttribute("YawFix") or 0
	local model = Instance.new("Model")
	model.Name = id
	local cf, size
	if inner:IsA("Model") then
		cf, size = inner:GetBoundingBox()
	else
		cf, size = inner.CFrame, inner.Size
	end
	if targetHeight and size.Y > 0 then
		local k = targetHeight / size.Y
		if inner:IsA("Model") then
			inner:ScaleTo(inner:GetScale() * k)
			cf, size = inner:GetBoundingBox()
		else
			inner.Size *= k
			size = inner.Size
		end
	end
	local root = newRoot()
	root.CFrame = CFrame.new(cf.Position.X, cf.Position.Y - size.Y / 2, cf.Position.Z)
	root.Parent = model
	model.PrimaryPart = root
	inner.Parent = model
	-- re-centre so pivot is the origin, then apply the yaw correction
	model:PivotTo(CFrame.new() * CFrame.Angles(0, math.rad(yaw), 0))
	root.CFrame = CFrame.new()
	model:SetAttribute("AI", true)
	return model
end

-- AI model first (scaled to targetHeight), recipe fallback.
function RB.Get(id: string?, recipe, targetHeight: number?, scale: number?)
	if id then
		local ai = RB.AIModel(id, targetHeight and targetHeight * (scale or 1) or nil)
		if ai then
			return ai
		end
	end
	return RB.Build(recipe, id, scale)
end

function RB.Height(model: Model): number
	local _, size = model:GetBoundingBox()
	return size.Y
end

-- Unanchors and welds every part to Root (for carried / moving physics-free attachments).
function RB.WeldAll(model: Model, massless: boolean?)
	local root = model.PrimaryPart
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			if d ~= root then
				-- Weld (nem WeldConstraint): a kliens a C0 eltolásával animálhatja (ClientAnim)
				local w = Instance.new("Weld")
				w.Name = "AnimWeld"
				w.Part0 = root
				w.Part1 = d
				w.C0 = root.CFrame:ToObjectSpace(d.CFrame)
				w.Parent = d
			end
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			if massless then
				d.Massless = true
			end
		end
	end
end

function RB.SetColor(model: Model, color: Color3, material: Enum.Material?, names: { [string]: boolean }?)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "Root" and (not names or names[d.Name]) then
			d.Color = color
			if material then
				d.Material = material
			end
		end
	end
end

function RB.Billboard(adornee: Instance, height: number, sizeX: number, sizeY: number, maxDist: number?)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Tag"
	bb.Size = UDim2.fromOffset(sizeX, sizeY)
	bb.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = maxDist or 120
	bb.Adornee = adornee :: any
	bb.Parent = adornee
	return bb
end

function RB.Label(parent: Instance, text: string, color: Color3?, sizeY: number?, posY: number?, bold: boolean?)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, 0, 0, sizeY or 20)
	l.Position = UDim2.new(0, 0, 0, posY or 0)
	l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 1
	local st = Instance.new("UIStroke")
	st.Thickness = bold == false and 1.5 or 2.5
	st.Color = Color3.fromRGB(16, 28, 62)
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.Parent = l
	l.Parent = parent
	return l
end

return RB
