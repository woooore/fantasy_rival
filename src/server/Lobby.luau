-- 대기실: 캐릭터 생성, 문과 상점 표시, 상호작용
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local Profile = require(script.Parent.Profile)
local Remotes = ReplicatedStorage.Remotes

local Lobby = {}
Lobby.picks = {} :: { [Player]: string }
Lobby.maps = {} :: { [Player]: string } -- 고른 맵. 없으면 무작위
Lobby.spawning = {} :: { [Player]: boolean } -- 캐릭터를 불러오는 중에는 대전을 시작하지 않습니다

local function inMatch(player: Player): boolean
	return player:GetAttribute("MatchId") ~= nil
end

-- 고른 직업의 무기를 대기실에서도 들고 다니게 합니다
function Lobby.showWeapon(player: Player)
	local character = player.Character
	if character and not inMatch(player) then
		local class = Lobby.picks[player] or "Warrior"
		Cosmetics.apply(character, class, Profile.look(player, class))
	end
end

function Lobby.spawn(player: Player)
	if player.Parent ~= Players or inMatch(player) then
		return
	end
	if Lobby.spawning[player] then
		return
	end
	Lobby.spawning[player] = true
	local ok, err = pcall(player.LoadCharacterAsync, player)
	Lobby.spawning[player] = nil
	if not ok then
		warn("캐릭터 생성 실패:", err)
	end
	local character = player.Character
	if not character or inMatch(player) then
		return
	end
	Lobby.showWeapon(player)
	local hum = character:WaitForChild("Humanoid", 5) :: Humanoid?
	if hum then
		hum.WalkSpeed = 20
		hum.Died:Once(function()
			task.wait(2)
			if player.Character == character then
				Lobby.spawn(player)
			end
		end)
	end
end

-- 나무판에 글씨 쓰기 (맵에서는 앞면이 +Z 쪽입니다)
local function write(part: BasePart, title: string, note: string?)
	local board = Instance.new("SurfaceGui")
	board.Face = Enum.NormalId.Back
	board.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	board.PixelsPerStud = 60
	board.LightInfluence = 0.4
	local function line(text: string, y: number, height: number, color: Color3, wrapped: boolean)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0.05, y)
		label.Size = UDim2.fromScale(0.9, height)
		label.Font = Enum.Font.Merriweather
		label.TextScaled = true
		label.TextWrapped = wrapped
		label.TextColor3 = color
		label.TextStrokeTransparency = 0.5
		label.TextStrokeColor3 = Color3.fromRGB(35, 20, 10)
		label.Text = text
		label.Parent = board
	end
	line(title, 0.05, if note then 0.27 else 0.9, Color3.fromRGB(255, 226, 150), false)
	if note then
		line(note, 0.36, 0.58, Color3.fromRGB(248, 236, 212), true)
	end
	board.Parent = part
end

local function floating(part: BasePart, title: string, height: number)
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromScale(12, 2.6)
	board.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	board.MaxDistance = 150
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.Merriweather
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 226, 150)
	label.TextStrokeTransparency = 0.3
	label.Text = title
	label.Parent = board
	board.Parent = part
end

local function prompt(part: BasePart, action: string, screen: string)
	local attachment = Instance.new("Attachment")
	attachment.Parent = part
	local item = Instance.new("ProximityPrompt")
	item.ActionText = action
	item.ObjectText = ""
	item.KeyboardKeyCode = Enum.KeyCode.E
	item.MaxActivationDistance = 14
	item.RequiresLineOfSight = false
	item.Parent = attachment
	item.Triggered:Connect(function(player)
		if not inMatch(player) then
			Remotes.Lobby:FireClient(player, "Open", screen)
		end
	end)
end

local function figure(name: string, class: string, look, position: Vector3, facing: Vector3)
	local body = Instance.new("HumanoidDescription")
	local skin, cloth = Color3.fromRGB(225, 185, 150), Color3.fromRGB(70, 65, 80)
	body.HeadColor, body.LeftArmColor, body.RightArmColor = skin, skin, skin
	body.TorsoColor, body.LeftLegColor, body.RightLegColor = cloth, cloth, cloth
	local model = Players:CreateHumanoidModelFromDescriptionAsync(body, Enum.HumanoidRigType.R15)
	model.Name = name
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	model:PivotTo(CFrame.lookAt(position, position + facing))
	;(model:WaitForChild("HumanoidRootPart") :: BasePart).Anchored = true
	Cosmetics.apply(model, class, look)
	model.Parent = Workspace.Lobby
end

function Lobby.setup()
	local lobby = Workspace:WaitForChild("Lobby")
	local gates = {
		{ "Practice", "훈련장", "봇과 싸우며 직업과 기술을 익히는 곳. 져도 잃는 것이 없습니다.", "훈련장 들어가기" },
		{ "PVP", "결투장", "1대1, 3대3, 4대4, 5대5. 친구와 파티를 맺으면 같은 팀으로 싸웁니다.", "결투장 들어가기" },
		{ "RPG", "모험의 문", "몬스터를 잡고 퀘스트로 성장하는 모험. 아직 문이 잠겨 있습니다.", "문 살펴보기" },
	}
	for _, gate in gates do
		write(lobby:WaitForChild("GatePlaque_" .. gate[1]) :: BasePart, gate[2])
		write(lobby:WaitForChild("SignBoard_" .. gate[1]) :: BasePart, gate[2], gate[3])
		prompt(lobby:WaitForChild("Portal" .. gate[1]) :: BasePart, gate[4], gate[1])
	end
	local counter = lobby:WaitForChild("ShopCounter") :: BasePart
	floating(counter, "왕실 상점", 14)
	prompt(counter, "상점 열기", "Shop")
	local crystal = lobby:WaitForChild("ClassCrystal") :: BasePart
	floating(crystal, "직업의 수정", 4.5)
	prompt(crystal, "직업 고르기", "Class")

	-- 상점 앞 진열: 물건을 입은 마네킹
	local spot = (lobby:WaitForChild("ShopSpot") :: BasePart).Position
	local west = Vector3.new(-1, 0, 0)
	local figures = {
		{ "상점 주인", "Mage", { Hat = "Hat_Wizard", Armor = "Armor_Robe", Weapon = "Mage_Star" }, spot + Vector3.new(0, 3, 0) },
		{ "진열 1", "Warrior", { Hat = "Hat_Knight", Armor = "Armor_Knight", Weapon = "Warrior_Aurora", Shield = "Shield_Aurora", Aura = "Aura_Aurora" }, spot + Vector3.new(-13, 3.2, -11) },
		{ "진열 2", "Rogue", { Hat = "Hat_Horns", Armor = "Armor_Dragon", Weapon = "Rogue_Shadow", Aura = "Aura_Dark" }, spot + Vector3.new(-13, 3.2, 11) },
	}
	for _, info in figures do
		task.spawn(function()
			local ok, err = pcall(figure, info[1], info[2], info[3], info[4], west)
			if not ok then
				warn("진열 생성 실패:", err)
			end
		end)
	end
end

return Lobby
