-- GiftFactory: builds gift models from GameConfig primitive recipes (server + client).
local Config = require(script.Parent.GameConfig)

local GiftFactory = {}

local giftById = {}
for _, g in ipairs(Config.Gifts) do
	giftById[g.Id] = g
end
GiftFactory.ById = giftById

local function rgb(t)
	return Color3.fromRGB(t[1], t[2], t[3])
end
GiftFactory.rgb = rgb

local function mat(name)
	local ok, m = pcall(function()
		return Enum.Material[name]
	end)
	return ok and m or Enum.Material.SmoothPlastic
end

local function newPart(model, body, name, size, cf, color, material, shape)
	local p
	if shape == "Wedge" then
		p = Instance.new("WedgePart")
	else
		p = Instance.new("Part")
		if shape == "Ball" then
			p.Shape = Enum.PartType.Ball
		elseif shape == "Cylinder" then
			p.Shape = Enum.PartType.Cylinder
		end
	end
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	if body then
		local w = Instance.new("WeldConstraint")
		w.Part0 = body
		w.Part1 = p
		w.Parent = p
	end
	return p
end

-- Returns a Model whose pivot is the bottom-center of the box. Body is the PrimaryPart.
function GiftFactory.Build(giftId: string, mutation: string?)
	local g = giftById[giftId]
	assert(g, "unknown gift " .. tostring(giftId))
	mutation = mutation or "None"
	local W, H, D = g.BoxSize[1], g.BoxSize[2], g.BoxSize[3]
	local model = Instance.new("Model")
	model.Name = g.Id
	local base = CFrame.new(0, H / 2, 0)
	local boxColor = rgb(g.BoxColor)
	local ribbon = rgb(g.RibbonColor)
	local body = newPart(model, nil, "Body", Vector3.new(W, H, D), base, boxColor, mat(g.Material), "Block")
	body.Massless = false
	model.PrimaryPart = body
	newPart(model, body, "Lid", Vector3.new(W + 0.12, 0.18, D + 0.12), base * CFrame.new(0, H / 2 + 0.09, 0), boxColor, mat(g.Material))
	newPart(model, body, "RibbonX", Vector3.new(W + 0.16, 0.06, 0.36), base * CFrame.new(0, H / 2 + 0.21, 0), ribbon, Enum.Material.SmoothPlastic)
	newPart(model, body, "RibbonZ", Vector3.new(0.36, 0.06, D + 0.16), base * CFrame.new(0, H / 2 + 0.21, 0), ribbon, Enum.Material.SmoothPlastic)
	newPart(model, body, "RibbonFront", Vector3.new(0.36, H + 0.12, 0.06), base * CFrame.new(0, 0, D / 2 + 0.035), ribbon, Enum.Material.SmoothPlastic)
	newPart(model, body, "RibbonBack", Vector3.new(0.36, H + 0.12, 0.06), base * CFrame.new(0, 0, -(D / 2 + 0.035)), ribbon, Enum.Material.SmoothPlastic)
	newPart(model, body, "RibbonLeft", Vector3.new(0.06, H + 0.12, 0.36), base * CFrame.new(-(W / 2 + 0.035), 0, 0), ribbon, Enum.Material.SmoothPlastic)
	newPart(model, body, "RibbonRight", Vector3.new(0.06, H + 0.12, 0.36), base * CFrame.new(W / 2 + 0.035, 0, 0), ribbon, Enum.Material.SmoothPlastic)
	newPart(model, body, "BowLeft", Vector3.new(0.48, 0.24, 0.28), base * CFrame.new(-0.28, H / 2 + 0.33, 0.7) * CFrame.Angles(0, 0, math.rad(25)), ribbon, Enum.Material.SmoothPlastic, "Ball")
	newPart(model, body, "BowRight", Vector3.new(0.48, 0.24, 0.28), base * CFrame.new(0.28, H / 2 + 0.33, 0.7) * CFrame.Angles(0, 0, math.rad(-25)), ribbon, Enum.Material.SmoothPlastic, "Ball")

	for _, m in ipairs(g.MotifParts or {}) do
		local r = m.Rotation or { 0, 0, 0 }
		local cf = base * CFrame.new(m.Offset[1], m.Offset[2], m.Offset[3])
			* CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
		local p = newPart(model, body, m.Name, Vector3.new(m.Size[1], m.Size[2], m.Size[3]), cf, rgb(m.Color), mat(m.Material), m.Shape)
		p.Transparency = m.Transparency or 0
	end

	-- Mutation overlay shell
	local mu = Config.Mutations[mutation]
	if mutation ~= "None" and mu then
		local shell = newPart(model, body, "MutationShell", Vector3.new(W + 0.3, H + 0.3, D + 0.3), base, rgb(mu.OverlayColor), mat(mu.Material))
		shell.Transparency = mu.Transparency
		if mu.ParticleRate > 0 then
			local pe = Instance.new("ParticleEmitter")
			pe.Color = ColorSequence.new(rgb(mu.OverlayColor))
			pe.Rate = mu.ParticleRate * 2
			pe.Lifetime = NumberRange.new(0.6, 1.2)
			pe.Speed = NumberRange.new(0.5, 1.5)
			pe.SpreadAngle = Vector2.new(30, 30)
			pe.Size = NumberSequence.new(0.25, 0)
			pe.LightEmission = 0.7
			pe.Parent = shell
		end
	end

	-- Rarity glow
	local rar = Config.Rarities[g.Rarity]
	if rar and rar.Glow then
		local light = Instance.new("PointLight")
		light.Color = rgb(rar.Color)
		light.Brightness = 1.2
		light.Range = 9
		light.Parent = body
	end
	if rar and rar.ParticleRate > 0 then
		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(rgb(rar.Color))
		pe.Rate = rar.ParticleRate * 2
		pe.Lifetime = NumberRange.new(0.5, 1)
		pe.Speed = NumberRange.new(0.5, 1.5)
		pe.SpreadAngle = Vector2.new(40, 40)
		pe.Size = NumberSequence.new(0.2, 0)
		pe.LightEmission = 0.8
		pe.Acceleration = Vector3.new(0, 1.5, 0)
		pe.Parent = body
	end

	model:SetAttribute("GiftId", g.Id)
	model:SetAttribute("Mutation", mutation)
	model.WorldPivot = CFrame.new()
	return model
end

function GiftFactory.DisplayName(giftId: string, mutation: string?)
	local g = giftById[giftId]
	if not g then
		return "?"
	end
	if mutation and mutation ~= "None" then
		return mutation .. " " .. g.Name
	end
	return g.Name
end

function GiftFactory.Stats(giftId: string, mutation: string?)
	local g = giftById[giftId]
	local mu = Config.Mutations[mutation or "None"] or Config.Mutations.None
	return {
		Buy = math.floor(g.BuyPrice * mu.PriceMultiplier),
		Income = g.IncomePerSecond * mu.IncomeMultiplier,
		Sell = math.floor(g.SellPrice * mu.SellMultiplier),
		Rarity = g.Rarity,
		Name = GiftFactory.DisplayName(giftId, mutation),
	}
end

return GiftFactory
