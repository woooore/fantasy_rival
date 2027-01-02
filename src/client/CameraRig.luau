-- 어깨너머 전투 카메라와, 대기 중 투기장을 도는 관전 카메라
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local CameraRig = {}

local yaw, pitch = 0, math.rad(-8)
local active = false
local menuOpen = false -- 메뉴를 고르는 동안에는 시점을 돌리지 않습니다
local zoom = 0 -- 활을 당기면 살짝 확대
local shake = 0
local SENSITIVITY = 0.0042
local stick = Vector2.zero

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { Workspace:WaitForChild("Arenas"), Workspace.Terrain }
params.IgnoreWater = true

UserInputService.InputChanged:Connect(function(input, processed)
	if not active or menuOpen then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		yaw -= input.Delta.X * SENSITIVITY
		pitch -= input.Delta.Y * SENSITIVITY
	elseif input.UserInputType == Enum.UserInputType.Touch and not processed then
		yaw -= input.Delta.X * SENSITIVITY * 1.6
		pitch -= input.Delta.Y * SENSITIVITY * 1.6
	elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
		stick = Vector2.new(input.Position.X, input.Position.Y)
	end
end)

-- 벽에 막히면 그 앞에서 멈춥니다
local function reach(from: Vector3, offset: Vector3): Vector3
	local hit = Workspace:Raycast(from, offset, params)
	return from + offset.Unit * (if hit then math.max(0, hit.Distance - 0.5) else offset.Magnitude)
end

-- 카메라가 내 캐릭터에 가까워질수록 내 화면에서만 캐릭터를 비춰 보이게 합니다
local FADE_FROM, FADE_TO = 7, 3.5
local faded: Model? = nil
local function fade(character: Model?, value: number)
	if faded and (faded ~= character or value <= 0) then
		for _, item in faded:GetDescendants() do
			if item:IsA("BasePart") or item:IsA("Decal") then
				item.LocalTransparencyModifier = 0
			end
		end
		faded = nil
	end
	if character and value > 0 then
		faded = character
		for _, item in character:GetDescendants() do
			if item:IsA("BasePart") or item:IsA("Decal") then
				item.LocalTransparencyModifier = value
			end
		end
	end
end

function CameraRig.start(root: BasePart)
	local look = root.CFrame.LookVector
	yaw, pitch = math.atan2(-look.X, -look.Z), math.rad(-8)
	active = true
end

function CameraRig.stop()
	fade(nil, 0)
	if active then
		active = false
		stick = Vector2.zero
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end
end

-- 대기실에서는 로블록스 기본 카메라를 씁니다
local inLobby = false
local lobbyCharacter: Model? = nil
function CameraRig.lobby()
	CameraRig.stop()
	local camera = Workspace.CurrentCamera
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not inLobby or character ~= lobbyCharacter then
		if hum then
			inLobby, lobbyCharacter = true, character
			camera.CameraSubject = hum
			hum.AutoRotate = true
		end
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
	end
end

function CameraRig.setZoom(value: number)
	zoom = value
end

function CameraRig.shake(amount: number)
	shake = math.max(shake, amount)
end

function CameraRig.update(dt: number, root: BasePart?, hum: Humanoid?, center: Vector3, freeMouse: boolean)
	inLobby = false
	menuOpen = freeMouse
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	if not active or not root or not hum then
		-- 싸우는 두 사람이 다 보이도록 위에서 천천히 돕니다
		local a = os.clock() * 0.06
		camera.FieldOfView = 60
		camera.CFrame = CFrame.lookAt(center + Vector3.new(math.sin(a) * 84, 62, math.cos(a) * 58), center + Vector3.new(0, 4, 0))
		return
	end
	UserInputService.MouseBehavior = if freeMouse then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
	UserInputService.MouseIconEnabled = freeMouse
	if stick.Magnitude > 0.15 then
		yaw -= stick.X * 3 * dt
		pitch += stick.Y * 2 * dt
	end
	pitch = math.clamp(pitch, math.rad(-65), math.rad(55))
	hum.AutoRotate = false
	if hum.Health > 0 and not root.Anchored then
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
	end
	local turn = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local pivot = root.Position + Vector3.new(0, 2, 0)
	-- 어깨 옆으로 먼저 나간 다음 뒤로 물러납니다. 등 뒤가 벽이어도 어깨너머 자리를 지켜서 뒤통수가 조준점을 가리지 않습니다
	local shoulder = reach(pivot, turn:VectorToWorldSpace(Vector3.new(2.2, 0.8, 0)))
	local pos = reach(shoulder, turn:VectorToWorldSpace(Vector3.new(0, 0, 11 - zoom * 3)))
	local gap = (pos - pivot).Magnitude
	fade(root.Parent :: Model, if gap < 1.5 then 1 else math.clamp((FADE_FROM - gap) / (FADE_FROM - FADE_TO), 0, 1) * 0.85)
	if shake > 0.01 then
		pos += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * shake
		shake *= math.exp(-10 * dt)
	end
	camera.FieldOfView = 72 - zoom * 14
	camera.CFrame = CFrame.new(pos) * turn
end

-- 대기실에서 겨누는 곳: 마우스가 가리키는 곳. 휴대폰과 게임패드는 캐릭터가 보는 쪽(nil)입니다
function CameraRig.lobbyAim(): Vector3?
	if not UserInputService.MouseEnabled or UserInputService:GetLastInputType().Name:sub(1, 7) == "Gamepad" then
		return nil
	end
	local mouse = UserInputService:GetMouseLocation()
	local ray = Workspace.CurrentCamera:ViewportPointToRay(mouse.X, mouse.Y)
	local aimParams = RaycastParams.new()
	aimParams.FilterType = Enum.RaycastFilterType.Exclude
	aimParams.FilterDescendantsInstances = { player.Character :: Instance }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 300, aimParams)
	return if hit then hit.Position else ray.Origin + ray.Direction * 300
end

-- 화면 가운데 조준점이 가리키는 월드 위치
function CameraRig.aimPoint(root: BasePart): Vector3
	local cf = Workspace.CurrentCamera.CFrame
	local skip = math.max(0, (root.Position - cf.Position):Dot(cf.LookVector)) + 1
	local from = cf.Position + cf.LookVector * skip
	local aimParams = RaycastParams.new()
	aimParams.FilterType = Enum.RaycastFilterType.Exclude
	aimParams.FilterDescendantsInstances = { player.Character :: Instance }
	aimParams.IgnoreWater = true
	local hit = Workspace:Raycast(from, cf.LookVector * 300, aimParams)
	return if hit then hit.Position else from + cf.LookVector * 300
end

return CameraRig
