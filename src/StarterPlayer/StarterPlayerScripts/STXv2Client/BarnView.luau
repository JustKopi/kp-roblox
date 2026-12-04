--!nonstrict
-- Steal The XMas v2 – pajta-tető (kliens): amíg a játékos (vagy a kamera) egy pajtában van,
-- annak a tetejét és oromzatát elhalványítjuk, így belülről is látszik a karám, és a kamera
-- sem ütközik a tetőbe (a Roblox kamera a ~átlátszó részeken átnéz).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local View = {}

local FADE = 0.55 -- áttetsző, de a tető látszik (a kamera ≥0.25-nél már átnéz rajta)

function View.Init()
	local world = workspace:WaitForChild("STXv2World", 60)
	local plots = world and world:WaitForChild("Plots", 60)
	if not plots then
		return
	end
	local barns = {}
	local function scan()
		table.clear(barns)
		for _, b in ipairs(plots:GetDescendants()) do
			if b:IsA("Model") and b.Name == "Barn" and b:GetAttribute("BarnSize") then
				local roof = {}
				for _, d in ipairs(b:GetDescendants()) do
					if d:IsA("BasePart") and d:GetAttribute("BarnRoof") then
						table.insert(roof, d)
					end
				end
				-- a pajta helyi kerete: a padló (a Barn a plot mappájában, mellette a Base.Floor)
				local floor = b.Parent:FindFirstChild("Base") and b.Parent.Base:FindFirstChild("Floor")
				local cf = floor and floor.CFrame or CFrame.new(b:GetAttribute("BarnCenter"))
				table.insert(barns, { CF = CFrame.new(cf.Position) * cf.Rotation, Size = b:GetAttribute("BarnSize"), Roof = roof, Faded = false })
			end
		end
	end
	scan()
	plots.DescendantAdded:Connect(function(d)
		if d:IsA("Model") and d.Name == "Barn" then
			task.defer(scan)
		end
	end)
	local function inside(b, pos: Vector3)
		local l = b.CF:PointToObjectSpace(pos)
		return math.abs(l.X) <= b.Size.X / 2 + 1 and math.abs(l.Z) <= b.Size.Z / 2 + 1 and l.Y > -3 and l.Y < b.Size.Y + 2
	end
	RunService.RenderStepped:Connect(function(dt)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local cam = workspace.CurrentCamera
		for _, b in ipairs(barns) do
			-- csak akkor halványul, ha a játékos bent van, és a kamera kintről, a falak fölül néz le;
			-- a kapu magasságából (bejáratnál) és belülről a tető rendes marad, így nem villan át
			local fade = false
			if root ~= nil and cam and inside(b, root.Position) and not inside(b, cam.CFrame.Position) then
				local camY = b.CF:PointToObjectSpace(cam.CFrame.Position).Y
				fade = camY > b.Size.Y * 0.55
			end
			-- lágy átmenet (nincs hirtelen ugrás a határon)
			local target = fade and FADE or 0
			local cur = b.Alpha or 0
			if cur ~= target then
				local step = dt * 3
				cur = target > cur and math.min(target, cur + step) or math.max(target, cur - step)
				b.Alpha = cur
				for _, p in ipairs(b.Roof) do
					p.LocalTransparencyModifier = cur
				end
			end
		end
	end)
end

return View
