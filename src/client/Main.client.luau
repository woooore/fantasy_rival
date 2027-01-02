-- 입력을 서버에 보내고 카메라, UI, 효과를 매 프레임 갱신합니다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Climb = require(ReplicatedStorage.Shared.Climb)
local Config = require(ReplicatedStorage.Shared.Config)
local Push = require(ReplicatedStorage.Shared.Push)
local CameraRig = require(script.Parent.CameraRig)
local Effects = require(script.Parent.Effects)
local FirstVisit = require(script.Parent.FirstVisit)
local Hud = require(script.Parent.Hud)
local Menu = require(script.Parent.Menu)
local QuestHud = require(script.Parent.QuestHud)
local Talk = require(script.Parent.Talk)
local Theme = require(script.Parent.Theme)
require(script.Parent.Signs)
local Remotes = ReplicatedStorage.Remotes

local player = Players.LocalPlayer
local current: Model? = nil
local held: { [string]: boolean } = {}

StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)

local KEYS = {
	[Enum.UserInputType.MouseButton1] = "Primary",
	[Enum.UserInputType.MouseButton2] = "Secondary",
	[Enum.KeyCode.Q] = "Skill1",
	[Enum.KeyCode.E] = "Skill2",
	[Enum.KeyCode.F] = "Skill3",
	[Enum.KeyCode.ButtonR2] = "Primary",
	[Enum.KeyCode.ButtonL2] = "Secondary",
	[Enum.KeyCode.ButtonL1] = "Skill1",
	[Enum.KeyCode.ButtonR1] = "Skill2",
	[Enum.KeyCode.ButtonY] = "Skill3",
}

local function parts(): (Model?, BasePart?, Humanoid?)
	local character = player.Character
	if not character or not character.Parent or not character:GetAttribute("Class") then
		return nil, nil, nil
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = character:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		return nil, nil, nil
	end
	return character, root, hum
end

-- 대기실에서는 마우스가 가리키는 쪽으로 몸을 돌려 무기를 씁니다
local function aimPoint(root: BasePart): Vector3
	if player:GetAttribute("MatchId") then
		return CameraRig.aimPoint(root)
	end
	local point = CameraRig.lobbyAim()
	if not point then
		return root.Position + root.CFrame.LookVector * 60
	end
	local to = Vector3.new(point.X, root.Position.Y, point.Z)
	if (to - root.Position).Magnitude > 1 then
		root.CFrame = CFrame.lookAt(root.Position, to)
	end
	return point
end

local function send(slot: string, down: boolean)
	local _, root, hum = parts()
	if not root or not hum or hum.Health <= 0 then
		held[slot] = nil
		return
	end
	if down and not player:GetAttribute("MatchId") and (slot ~= "Primary" or Menu.busy()) then
		return -- 대기실에서는 기본 무기만. 창을 열어 둔 동안에는 쓰지 않습니다
	end
	if (down and not Menu.paused and not Talk.open) or held[slot] then
		held[slot] = if down then true else nil
		Remotes.Action:FireServer(slot, down, aimPoint(root))
		if down then
			FirstVisit.used(slot)
		end
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	local slot = KEYS[input.KeyCode] or KEYS[input.UserInputType]
	if input.KeyCode == Enum.KeyCode.M and not processed then
		Menu.toggle()
	elseif input.KeyCode == Enum.KeyCode.B and not processed then
		Menu.dress()
	elseif slot and not processed then
		send(slot, true)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	local slot = KEYS[input.KeyCode] or KEYS[input.UserInputType]
	if slot then
		send(slot, false)
	end
end)
-- 창을 벗어나면 누르고 있던 버튼을 놓은 것으로 처리
UserInputService.WindowFocusReleased:Connect(function()
	for slot in table.clone(held) do
		send(slot, false)
	end
end)

Hud.onSlot = send
Effects.onHit = Hud.hit

Remotes.Impulse.OnClientEvent:Connect(function(velocity: Vector3, duration: number, mode: string?)
	local _, root = parts()
	if root then
		Push(root, velocity, duration, mode)
	end
end)

local aimAt = 0
RunService:BindToRenderStep("ArenaCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local id = player:GetAttribute("MatchId")
	local state = if id then ReplicatedStorage.Matches:FindFirstChild(id) else nil
	local character, root, hum = parts()
	local alive = hum ~= nil and hum.Health > 0
	if id and character and root and alive then
		if current ~= character then
			current = character
			table.clear(held)
			CameraRig.start(root)
		end
	else
		current = nil
		CameraRig.stop()
	end
	if id then
		local center = state and state:GetAttribute("Center") or Vector3.zero
		CameraRig.update(dt, if alive then root else nil, hum, center, Menu.paused or Talk.open)
	else
		CameraRig.lobby()
		if hum then
			hum.AutoRotate = next(held) == nil or CameraRig.lobbyAim() == nil -- 무기를 쓰는 동안에는 겨누는 쪽을 봅니다
		end
	end
	Hud.lobby(id == nil and alive and not Menu.busy(), character)
	-- 버튼을 누르고 연속으로 쏠 때 조준점이 따라오게 합니다
	if root and alive and next(held) and os.clock() > aimAt then
		aimAt = os.clock() + 0.05
		Remotes.Action:FireServer("Aim", true, aimPoint(root))
	end
	Theme.update(state and state:GetAttribute("Map"))
	Menu.update(state)
	QuestHud.update(state, root)
	FirstVisit.coach(dt, state, hum, Menu.paused)
	local power = Hud.update(dt, state, character, hum)
	CameraRig.setZoom(power or 0)
	Effects.updateArrows(dt)
end)

RunService.PreSimulation:Connect(Effects.updateRigs)

-- 맵과 닿아서 생기는 움직임: 미끄럼틀, 바람 승강기, 도적의 벽 타기
local mapParams = RaycastParams.new()
mapParams.FilterType = Enum.RaycastFilterType.Include
mapParams.FilterDescendantsInstances = { Workspace:WaitForChild("Arenas"), Workspace.Terrain }
mapParams.IgnoreWater = true
RunService.PreSimulation:Connect(function()
	local character, root, hum = parts()
	if not character or not root or not hum or hum.Health <= 0 then
		return
	end
	-- 놀이터 미끄럼틀: 올라서면 아래로 미끄러집니다
	local floor = Workspace:Raycast(root.Position, Vector3.new(0, -4, 0), mapParams)
	if floor and floor.Instance.Name == "Slide" and not root:FindFirstChild("PushForce") then
		local n = floor.Normal
		local down = Vector3.new(n.X * n.Y, n.Y * n.Y - 1, n.Z * n.Y)
		if down.Magnitude > 0.05 then
			root.AssemblyLinearVelocity = down.Unit * 48
		end
	end
	-- 주차타워 바람 승강기: 안에 있으면 떠오릅니다. 원하는 층에서 옆으로 걸어 나가면 됩니다
	local id = player:GetAttribute("MatchId")
	local state = if id then ReplicatedStorage.Matches:FindFirstChild(id) else nil
	local lift = state and Config.Maps[state:GetAttribute("Map")].Lift
	if lift then
		local offset = root.Position - state:GetAttribute("Center")
		if math.abs(offset.X) < lift.Half and math.abs(offset.Z) < lift.Half and offset.Y < lift.Top + 3 then
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X, math.clamp((lift.Top - offset.Y) * 6, -10, lift.Speed), v.Z)
		end
	end
	local t = Workspace:GetServerTimeNow()
	if (character:GetAttribute("ClimbUntil") or 0) > t and (character:GetAttribute("StunUntil") or 0) <= t
		and not root:FindFirstChild("PushForce") then
		Climb(root, hum.MoveDirection, Config.Classes.Rogue.Slots.Skill1.Speed, mapParams)
	end
end)
