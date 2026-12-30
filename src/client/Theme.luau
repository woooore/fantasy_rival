-- 맵마다 다른 하늘빛과 날씨. 각자 화면에서만 바뀝니다
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)

local Theme = {}
local KEYS = { "Ambient", "OutdoorAmbient", "Brightness", "ClockTime" }
local default = {}
for _, key in KEYS do
	default[key] = (Lighting :: any)[key]
end
local current: string? = nil
local air: Atmosphere? = nil

-- 카메라 머리 위에서 내리는 눈
local cloud = Instance.new("Part")
cloud.Name = "SnowCloud"
cloud.Size = Vector3.new(90, 1, 90)
cloud.Anchored = true
cloud.CanCollide, cloud.CanQuery, cloud.CanTouch = false, false, false
cloud.Transparency = 1
local flakes = Instance.new("ParticleEmitter")
flakes.Texture = "rbxasset://textures/particles/smoke_main.dds"
flakes.EmissionDirection = Enum.NormalId.Bottom
flakes.Rate = 320
flakes.Lifetime = NumberRange.new(3.5, 4.5)
flakes.Speed = NumberRange.new(9, 13)
flakes.SpreadAngle = Vector2.new(12, 12)
flakes.Size = NumberSequence.new(0.28)
flakes.Transparency = NumberSequence.new(0.15)
flakes.LightInfluence = 0.4
flakes.Enabled = false
flakes.Parent = cloud
cloud.Parent = Workspace

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { Workspace:WaitForChild("Arenas"), Workspace.Terrain }
params.IgnoreWater = true

function Theme.update(map: string?)
	if map ~= current then
		current = map
		local info = map and Config.Maps[map]
		local light = info and info.Light or {}
		for _, key in KEYS do
			(Lighting :: any)[key] = if light[key] ~= nil then light[key] else default[key]
		end
		if air then
			air:Destroy()
			air = nil
		end
		if info and info.Air then
			local new = Instance.new("Atmosphere")
			new.Density, new.Haze, new.Color = info.Air.Density, info.Air.Haze, info.Air.Color
			new.Parent = Lighting
			air = new
		end
	end
	local snowing = map ~= nil and Config.Maps[map] ~= nil and Config.Maps[map].Snowing == true
	if snowing then
		local position = Workspace.CurrentCamera.CFrame.Position
		cloud.Position = position + Vector3.new(0, 26, 0)
		-- 지붕 아래에서는 눈이 내리지 않게 합니다
		snowing = Workspace:Raycast(position, Vector3.new(0, 26, 0), params) == nil
	end
	flakes.Enabled = snowing
end

return Theme
