--!nonstrict
-- Titkos dísz közelében sötét, lila árnyalatú kép (2026-12-07)
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local SecretFX = {}

local RANGE = 90

function SecretFX.Init()
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "STXSecretCC"
	cc.Enabled = false
	cc.Parent = Lighting
	local folder = workspace:WaitForChild("STXv2World"):WaitForChild("Eggs", 30)
	local shown = 0
	while true do
		task.wait(0.25)
		local char = Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local k = 0
		if root and folder then
			for _, m in ipairs(folder:GetChildren()) do
				if m:GetAttribute("Secret") and m.PrimaryPart then
					local d = (m.PrimaryPart.Position - root.Position).Magnitude
					k = math.max(k, math.clamp(1 - d / RANGE, 0, 1))
				end
			end
		end
		k = math.floor(k * 10) / 10
		if k ~= shown then
			shown = k
			cc.Enabled = k > 0
			TweenService:Create(cc, TweenInfo.new(0.3), {
				Brightness = -0.18 * k,
				Contrast = 0.25 * k,
				Saturation = -0.35 * k,
				TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(190, 150, 255), k),
			}):Play()
		end
	end
end

return SecretFX
