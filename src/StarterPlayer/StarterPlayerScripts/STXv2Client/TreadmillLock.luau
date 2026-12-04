--!nonstrict
-- Steal The XMas v2 – futópad-rögzítés (kliens).
-- A karaktert a kliens szimulálja, ezért itt a legbiztosabb megfogni: aki futópadon áll,
-- az nem juthat túl a konzolon, és oldalra/hátra sem sétálhat le: csak ugrással lehet leszállni.
-- Minden futópadra érvényes (ingyenes, szorzós és a pajta futópadjai is).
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

local NAMES = { Treadmill = true, PaidTreadmill = true }

-- a futópad "eleje" (konzol): név szerint, különben a legmagasabb, szinte teljes szélességű elem oldala
local function frontSide(pivot, body, mn, mx)
	local cMn, cMx = boundsIn(pivot, (function()
		local list = {}
		for _, d in ipairs(body) do
			local a = d
			while a and not NAMES[a.Name] do
				if a.Name:lower():find("console") then
					table.insert(list, d)
					break
				end
				a = a.Parent
			end
		end
		return list
	end)())
	if cMn and (cMx.Z - cMn.Z) < (mx.Z - mn.Z) * 0.5 then
		return (cMn.Z + cMx.Z) / 2 < 0, cMn, cMx
	end
	local best, bestTop
	for _, d in ipairs(body) do
		local lo, hi = boundsIn(pivot, { d })
		if (hi.X - lo.X) > (mx.X - mn.X) * 0.4 and (hi.Z - lo.Z) < (mx.Z - mn.Z) * 0.4 and (not bestTop or hi.Y > bestTop) then
			best, bestTop = { lo, hi }, hi.Y
		end
	end
	if best then
		return (best[1].Z + best[2].Z) / 2 < 0, best[1], best[2]
	end
	return true, nil, nil
end

local function scan()
	local w = workspace:FindFirstChild("STXv2World")
	if not w then
		return
	end
	local list = {}
	for _, m in ipairs(w:GetDescendants()) do
		if m:IsA("Model") and NAMES[m.Name] then
			local pivot = m:GetPivot()
			local body = {}
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") and not SKIP[d.Name] then
					table.insert(body, d)
				end
			end
			local mn, mx = boundsIn(pivot, body)
			if mn then
				local frontNeg, cMn, cMx = frontSide(pivot, body, mn, mx)
				local front, back
				if frontNeg then
					front = cMx and (cMx.Z + 0.9) or (mn.Z + 2.4)
					back = mx.Z - 0.6
				else
					front = cMn and (cMn.Z - 0.9) or (mx.Z - 2.4)
					back = mn.Z + 0.6
				end
				table.insert(list, {
					CF = pivot,
					Mn = mn,
					Mx = mx,
					ZLo = math.min(front, back),
					ZHi = math.max(front, back),
					XLo = math.min(mn.X + 0.7, (mn.X + mx.X) / 2),
					XHi = math.max(mx.X - 0.7, (mn.X + mx.X) / 2),
				})
			end
		end
	end
	pads = list
end

-- Aki a futópadon áll, azt a pad megtartja: előre (a konzolon át), hátra és oldalra sem lehet lesétálni,
-- csak ugrással. A sebességet meghagyjuk, így a karakter helyben fut (futóanimáció).
local AIR = { [Enum.HumanoidStateType.Jumping] = true, [Enum.HumanoidStateType.Freefall] = true }
local function step()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or #pads == 0 or AIR[hum:GetState()] then
		return
	end
	local pos = root.Position
	for _, pad in ipairs(pads) do
		local p = pad.CF:PointToObjectSpace(pos)
		-- a futószalag fölött áll (a talajon mellette álló játékos gyökere alacsonyabban van);
		-- a tartomány kicsit nagyobb a padnál, hogy egy gyors képkocka alatt se lehessen kicsúszni belőle
		if p.X > pad.Mn.X - 1 and p.X < pad.Mx.X + 1 and p.Y > pad.Mn.Y + 3.7 and p.Y < pad.Mx.Y + 4 and p.Z > pad.Mn.Z - 3 and p.Z < pad.Mx.Z + 3 then
			local cx = math.clamp(p.X, pad.XLo, pad.XHi)
			local cz = math.clamp(p.Z, pad.ZLo, pad.ZHi)
			if cx ~= p.X or cz ~= p.Z then
				local back = pad.CF:PointToWorldSpace(Vector3.new(cx, p.Y, cz))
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
