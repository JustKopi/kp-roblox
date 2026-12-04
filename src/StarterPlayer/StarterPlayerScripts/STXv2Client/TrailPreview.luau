--!nonstrict
-- A szalagokat rövid szakaszokból vetítjük a kártyára, így bármilyen képaránynál összeérnek.
local RunService = game:GetService("RunService")
local Trails = require(game:GetService("ReplicatedStorage"):WaitForChild("STXv2"):WaitForChild("TrailConfig"))

local TrailPreview = {}
local active = {}
local connection

local function setActive(frame, draw)
	active[frame] = draw
	if next(active) and not connection then
		local pending = 0
		connection = RunService.RenderStepped:Connect(function(dt)
			pending += dt
			if pending < 1 / 24 then return end
			local step = pending
			pending = 0
			for _, update in pairs(active) do update(step) end
		end)
	elseif not next(active) and connection then
		connection:Disconnect()
		connection = nil
	end
end

function TrailPreview.Def(trailId: string)
	return Trails.ById[trailId]
end

local function tint(keys, age)
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if age <= b.Time then
			return a.Value:Lerp(b.Value, (age - a.Time) / (b.Time - a.Time))
		end
	end
	return keys[#keys].Value
end

function TrailPreview.Build(parent: GuiObject, trailId: string, big: boolean?): Frame
	local frame = Instance.new("Frame")
	frame.Name = "TrailPreview"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(13, 19, 34)
	frame.BorderSizePixel = 0
	frame.ClipsDescendants = true
	frame.ZIndex = parent.ZIndex
	frame.Parent = parent

	local def = TrailPreview.Def(trailId)
	if not def then return frame end
	local orbit = def.Orbit
	local core = Trails.Seq(def.Core).Keypoints
	local glow = Trails.Seq(def.Glow).Keypoints
	local function sprite(class, layer)
		local object = Instance.new(class)
		object.AnchorPoint = Vector2.new(0.5, 0.5)
		object.BorderSizePixel = 0
		object.ZIndex = frame.ZIndex + layer
		object.Parent = frame
		return object
	end

	local segments = big and 16 or 9
	local ribbons = {}
	local function ribbon(keys, strand, thickness, opacity, layer, solid)
		local pieces = {}
		for j = 1, segments do
			local piece = sprite("Frame", layer)
			piece.BackgroundTransparency = 1 - opacity * (1 - (j - 1) / segments)
			piece.BackgroundColor3 = solid or Color3.new(1, 1, 1)
			if not solid then
				local gradient = Instance.new("UIGradient")
				-- Végig megőrizzük a cukorkacsíkok éles színváltásait is.
				local a, b = (j - 1) / segments, j / segments
				local points = { ColorSequenceKeypoint.new(0, tint(keys, a)) }
				for _, key in ipairs(keys) do
					if key.Time > a + 0.0001 and key.Time < b - 0.0001 then
						table.insert(points, ColorSequenceKeypoint.new((key.Time - a) * segments, key.Value))
					end
				end
				table.insert(points, ColorSequenceKeypoint.new(1, tint(keys, b)))
				gradient.Color = ColorSequence.new(points)
				gradient.Parent = piece
			end
			pieces[j] = piece
		end
		table.insert(ribbons, { Pieces = pieces, Strand = strand, Width = thickness })
	end
	ribbon(glow, 0, 0.22, 0.34, 1)
	ribbon(core, 0, 0.075, 1, 3)
	local orbs = {}
	for i = 1, orbit.Count do
		local color = Trails.OrbitColor(def, i)
		ribbon(glow, i, orbit.Width * 0.08, 0.85, 2, color)
		local orb = sprite("Frame", 5)
		orb.BackgroundColor3 = color
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = orb
		orbs[i] = orb
	end

	local particles = {}
	local count = (big and 18 or 7) + orbit.Count
	for i = 1, count do
		local img = sprite("ImageLabel", 4)
		img.BackgroundTransparency = 1
		img.Image = def.Particle.Tex
		local rgb = def.Particle.Color
		if i % 4 == 0 and def.Smoke then
			img.Image, rgb = Trails.Tex.Smoke, def.Smoke
		elseif i % 3 == 0 and def.Step.Count > 0 then
			img.Image, rgb = Trails.Tex[def.Step.Texture], def.Light
		end
		img.ImageColor3 = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
		particles[i] = img
	end

	local time = 0
	local function draw(dt)
		time += dt
		local size = frame.AbsoluteSize
		if size.X < 1 or size.Y < 1 then return end
		local unit = math.min(size.X, size.Y)
		local phase = time * orbit.Speed
		local function point(age, strand)
			local x = (0.82 - age * 0.72 + 0.034 * math.sin(time * 1.8)) * size.X
			local y = (0.5 + 0.14 * math.sin(time * 2.4 - age * 5) + age * 0.08) * size.Y
			if strand > 0 then
				local offset = Trails.OrbitOffset(def, strand, phase - age * orbit.Speed)
				x += offset.Z * unit * 0.09
				y -= (offset.Y + offset.X * 0.42) * unit * 0.15
			end
			return Vector2.new(x, y)
		end
		local hue = def.Id == "Aurora" and (0.53 + 0.11 * math.sin(time)) or time * 0.13
		for _, row in ipairs(ribbons) do
			local start = point(0, row.Strand)
			for j, piece in ipairs(row.Pieces) do
				local age = j / segments
				local finish = point(age, row.Strand)
				local delta = finish - start
				local mid = (start + finish) * 0.5
				piece.Position = UDim2.fromOffset(mid.X, mid.Y)
				piece.Size = UDim2.fromOffset(delta.Magnitude + 1, math.max(1, unit * row.Width * (1.04 - age * 0.88)))
				piece.Rotation = math.deg(math.atan2(delta.Y, delta.X))
				if def.Hue and row.Strand == 0 then
					piece.BackgroundColor3 = Color3.fromHSV((hue + age * 0.36) % 1, 0.48, 1)
				end
				start = finish
			end
		end
		for i, orb in ipairs(orbs) do
			local pos = point(0, i)
			local diameter = math.max(3, unit * orbit.Size * 0.38)
			orb.Position = UDim2.fromOffset(pos.X, pos.Y)
			orb.Size = UDim2.fromOffset(diameter, diameter)
		end
		for i, img in ipairs(particles) do
			local age = (time * (0.56 + i % 4 * 0.08) + i * 0.618) % 1
			local pos = point(age, 0)
			local drift = math.sin(i * 19) * 0.46 - def.Step.Lift * 0.023
			local diameter = math.max(3, unit * def.Particle.Size * (0.16 + i % 3 * 0.05) * (1 - age * 0.5))
			img.Size = UDim2.fromOffset(diameter, diameter)
			img.Position = UDim2.fromOffset(pos.X, pos.Y + drift * unit * age)
			img.Rotation = i * 37 + time * 45
			img.ImageTransparency = 1 - math.sin(math.pi * age) ^ 0.65
		end
	end

	-- Rejtett szülő, letiltott képernyő vagy áthelyezés esetén is leáll az animáció.
	local watchers = {}
	local destroyed = false
	local function refresh()
		if destroyed then return end
		local visible = frame:IsDescendantOf(game)
		local node = frame
		while visible and node do
			if node:IsA("GuiObject") then visible = node.Visible end
			if node:IsA("LayerCollector") then visible = node.Enabled end
			node = node.Parent
		end
		setActive(frame, visible and draw or nil)
		if visible then draw(0) end
	end
	local function unwatch()
		for _, signal in ipairs(watchers) do signal:Disconnect() end
		table.clear(watchers)
	end
	local function watch()
		if destroyed then return end
		unwatch()
		local node = frame
		while node do
			local prop = node:IsA("GuiObject") and "Visible" or node:IsA("LayerCollector") and "Enabled"
			if prop then
				table.insert(watchers, node:GetPropertyChangedSignal(prop):Connect(refresh))
			end
			node = node.Parent
		end
		refresh()
	end
	frame.Destroying:Connect(function()
		destroyed = true
		unwatch()
		setActive(frame, nil)
	end)
	frame.AncestryChanged:Connect(watch)
	watch()
	return frame
end

return TrailPreview
