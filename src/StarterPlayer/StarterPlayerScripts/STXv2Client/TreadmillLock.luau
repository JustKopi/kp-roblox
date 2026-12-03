--!nonstrict
-- Steal The XMas v2 – futópad-rögzítés (kliens).
-- A karaktert a kliens szimulálja, ezért itt a legbiztosabb megfogni: aki a szorzós (fizetős) futópadon áll,
-- az nem juthat túl a konzolon. A pozíciót a konzol mögé rakjuk vissza, a sebességet meghagyjuk,
-- így a karakter helyben fut (fut a futóanimáció), pont mint egy igazi futópadon.
-- Hátrafelé (és oldalra ugorva) szabadon le lehet lépni.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Lock = {}

local SKIP = { Root = true, PromptAnchor = true, Collider = true, BeltAnchor = true }
local pads = {}

local function boundsIn(pivot: CFrame, parts)
	local mn, mx
	for _, d in ipairs(parts) do
		local cf, size = d.CFrame, d.Size
		for _, sx in ipairs({ -0.5, 0.5 }) do
			for _, sy in ipairs({ -0.5, 0.5 }) do
				for _, sz in ipairs({ -0.5, 0.5 }) do
					local p = pivot:PointToObjectSpace(cf * Vector3.new(size.X * sx, size.Y * sy, size.Z * sz))
					mn = mn and mn:Min(p) or p
					mx = mx and mx:Max(p) or p
				end
			end
		end
	end
	return mn, mx
end

local function scan()
	local w = workspace:FindFirstChild("STXv2World")
	local tr = w and w:FindFirstChild("Training")
	if not tr then
		return
	end
	local list = {}
	for _, m in ipairs(tr:GetChildren()) do
		if m:IsA("Model") and m.Name == "PaidTreadmill" then
			local pivot = m:GetPivot()
			local body, console = {}, {}
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") and not SKIP[d.Name] then
					table.insert(body, d)
					local a = d
					while a and a ~= m do
						if a.Name:lower():find("console") then
							table.insert(console, d)
							break
						end
						a = a.Parent
					end
				end
			end
			local mn, mx = boundsIn(pivot, body)
			if mn then
				local cMn, cMx = boundsIn(pivot, console)
				local frontNeg = true -- a konzol a -Z végen (a modellekben így van)
				local limit
				if cMn and (cMx.Z - cMn.Z) < (mx.Z - mn.Z) * 0.5 then
					frontNeg = (cMn.Z + cMx.Z) / 2 < 0
					limit = frontNeg and (cMx.Z + 0.8) or (cMn.Z - 0.8)
				else
					limit = mn.Z + 2.4
				end
				table.insert(list, { CF = pivot, Mn = mn, Mx = mx, Limit = limit, FrontNeg = frontNeg })
			end
		end
	end
	pads = list
end

local function step()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or #pads == 0 then
		return
	end
	local pos = root.Position
	for _, pad in ipairs(pads) do
		local p = pad.CF:PointToObjectSpace(pos)
		if p.X > pad.Mn.X - 0.2 and p.X < pad.Mx.X + 0.2 and p.Y > -1 and p.Y < pad.Mx.Y + 4 and p.Z > pad.Mn.Z - 1 and p.Z < pad.Mx.Z + 1 then
			local past = pad.FrontNeg and (p.Z < pad.Limit) or (not pad.FrontNeg and p.Z > pad.Limit)
			if past then
				local back = pad.CF:PointToWorldSpace(Vector3.new(p.X, p.Y, pad.Limit))
				root.CFrame = CFrame.new(back) * root.CFrame.Rotation
			end
			return
		end
	end
end

function Lock.Init()
	task.spawn(function()
		while true do
			pcall(scan)
			task.wait(#pads == 0 and 2 or 10)
		end
	end)
	RunService.Heartbeat:Connect(function()
		local ok, err = pcall(step)
		if not ok then
			warn("[STXv2] treadmill lock", err)
		end
	end)
end

return Lock
