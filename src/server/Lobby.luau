-- 대기실: 캐릭터 생성, 문과 상점 표시, 상호작용
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local Items = require(ReplicatedStorage.Shared.Items)
local Combat = require(script.Parent.Combat)
local Profile = require(script.Parent.Profile)
local Remotes = ReplicatedStorage.Remotes

local Lobby = {}
Lobby.picks = {} :: { [Player]: string }
Lobby.spawning = {} :: { [Player]: boolean } -- 캐릭터를 불러오는 중에는 대전을 시작하지 않습니다

local function inMatch(player: Player): boolean
	return player:GetAttribute("MatchId") ~= nil
end

-- 대기실 장난: 모두가 서로 다른 편이라 누구에게나 무기를 휘두를 수 있습니다. 피해는 없습니다
local playground = Combat.newMatch({})
playground.play, playground.live = true, true
local function stopPlaying(f)
	Combat.remove(f)
	local i = table.find(playground.players, f.player)
	if i then
		table.remove(playground.players, i)
	end
end

-- 대전에 들어갔거나 나간 사람을 뺍니다. Combat.step보다 먼저 부릅니다
function Lobby.step()
	for i = #playground.fighters, 1, -1 do
		local f = playground.fighters[i]
		if f.player.Parent ~= Players or inMatch(f.player) or f.player.Character ~= f.model then
			stopPlaying(f)
		end
	end
end

-- 고른 직업의 무기를 대기실에서도 들고 다니고 쓸 수 있게 합니다
function Lobby.showWeapon(player: Player)
	local character = player.Character
	if character and not inMatch(player) then
		local class = Lobby.picks[player] or "Warrior"
		local old = Combat.fighterOf(player)
		if old then
			stopPlaying(old)
		end
		character:SetAttribute("DrawStart", nil)
		Combat.newFighter(playground, player.UserId, character, class, player, Profile.look(player, class))
		table.insert(playground.players, player)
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
		hum.WalkSpeed = Config.LobbySpeed
		hum.Died:Once(function()
			task.wait(2)
			if player.Character == character then
				Lobby.spawn(player)
			end
		end)
	end
end

-- 안내판에 글씨 쓰기 (맵에서는 앞면이 +Z 쪽입니다)
local function write(part: BasePart, title: string, note: string?)
	local board = Instance.new("SurfaceGui")
	board.Face = Enum.NormalId.Back
	board.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	board.PixelsPerStud = math.min(60, 800 / part.Size.X) -- 자동 크기 글씨는 100픽셀까지만 커져서 큰 판은 성기게 그립니다
	board.LightInfluence = 0
	board.Brightness = 1.4
	local function line(text: string, y: number, height: number, color: Color3)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0.05, y)
		label.Size = UDim2.fromScale(0.9, height)
		label.Font = Enum.Font.GothamBlack
		label.TextWrapped = true
		label.TextScaled = true
		label.TextColor3 = color
		label.Text = text
		label.Parent = board
		return label
	end
	-- 제목은 한 줄로 가장 크게. 줄바꿈 없이 자동 크기를 쓰면 글씨가 아주 작아져서 크기를 직접 계산합니다
	local wide = 0
	for _, code in utf8.codes(title) do
		wide += if code == 32 then 0.35 elseif code < 128 then 0.75 else 1
	end
	local height = if note then 0.5 else 0.9
	local top = line(title, 0.05, height, Color3.new(1, 1, 1))
	top.TextScaled, top.TextWrapped = false, false
	top.TextSize = math.min(100, part.Size.Y * board.PixelsPerStud * height * 0.85, part.Size.X * board.PixelsPerStud * 0.88 / wide)
	if note then
		line(note, 0.6, 0.3, Color3.fromRGB(150, 225, 255))
	end
	board.Parent = part
end

local function floating(part: BasePart, title: string, height: number, color: Color3?)
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromScale(12, 2.6)
	board.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	board.MaxDistance = 150
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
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
		{ "Target", "과녁 연습", "마음껏 쏘고 베기", "연습하기" },
		{ "Bot", "봇전", "초급 · 중급 · 고급", "싸우기" },
		{ "PVP", "플레이어와의 대결", "1대1 · 팀전 · 개인전", "대결하기" },
		{ "RPG", "솔로 모험", "마을 · 퀘스트 · 전직", "모험하기" },
	}
	for _, gate in gates do
		write(lobby:WaitForChild("GatePlaque_" .. gate[1]) :: BasePart, gate[2], gate[3])
		prompt(lobby:WaitForChild("Portal" .. gate[1]) :: BasePart, gate[4], gate[1])
	end
	local counter = lobby:WaitForChild("ShopCounter") :: BasePart
	floating(counter, "상점", 14)
	floating(counter, "오늘만 최대 " .. Items.Deals.Rare .. "% 할인!", 16.8, Color3.fromRGB(255, 205, 80))
	prompt(counter, "상점 열기", "Shop")
	local crystal = lobby:WaitForChild("ClassCrystal") :: BasePart
	floating(crystal, "직업 고르기", 4.5)
	prompt(crystal, "직업 고르기", "Class")

	local wardrobe = lobby:WaitForChild("Wardrobe") :: BasePart
	floating(wardrobe, "내 옷장", 10)
	prompt(wardrobe, "옷장 열기", "Closet")
	local wheel = lobby:WaitForChild("WheelSpot") :: BasePart -- 돌아가는 판과 위의 무료 간판은 화면 쪽 Wheel.luau가 여기에 세웁니다
	prompt(wheel, "돌림판 돌리기", "Wheel")
	local bigScreen = lobby:WaitForChild("BigScreen") :: BasePart
	write(bigScreen, "FANTASY RIVAL", "여러 사람과 함께 대기실을 쓰고 겨뤄 보세요")
	task.spawn(function()
		local board = bigScreen:FindFirstChildOfClass("SurfaceGui")
		local labels = {}
		if board then
			for _, child in board:GetChildren() do
				if child:IsA("TextLabel") then
					table.insert(labels, child)
				end
			end
		end
		local sub = labels[2]
		while bigScreen.Parent do
			if sub then
				local total = #Players:GetPlayers()
				local fighting = #ReplicatedStorage.Matches:GetChildren()
				local openText = ReplicatedStorage:GetAttribute("QueueNotice")
				sub.Text = if type(openText) == "string" and openText ~= ""
					then openText
					else string.format("현재 대기실 서버 %d명 접속 중  ·  진행 중인 전투 %d개", total, fighting)
			end
			task.wait(1.5)
		end
	end)

	-- 상점과 옷장 앞 진열: 파는 옷과 스킨을 입은 마네킹
	local spot = (lobby:WaitForChild("ShopSpot") :: BasePart).Position
	local closet = wardrobe.Position * Vector3.new(1, 0, 1) + Vector3.new(0, 3.75, -10.1)
	local west, north = Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1)
	local figures = {
		{ "상점 주인", "Mage", { Hat = "Hat_Wizard", Armor = "Armor_Robe", Weapon = "Mage_Boba" }, spot + Vector3.new(0, 3, 0) },
		{ "진열 1", "Warrior", { Hat = "Hat_Crown", Armor = "Armor_Knight", Weapon = "Warrior_Glowstick", Shield = "Shield_Tambourine", Aura = "Aura_Aurora" }, spot + Vector3.new(-13, 3.2, -11) },
		{ "진열 2", "Rogue", { Hat = "Hat_Horns", Armor = "Armor_Dragon", Weapon = "Rogue_Pizza", Aura = "Aura_Fire" }, spot + Vector3.new(-13, 3.2, 11) },
		{ "진열 3", "Mage", { Hat = "Hat_Tiara", Armor = "Armor_Fairy", Weapon = "Mage_Basic" }, closet + Vector3.new(-8.6, 0, 0), north },
		{ "진열 4", "Archer", { Hat = "Hat_Bunny", Armor = "Armor_BunnyHood", Weapon = "Archer_Basic" }, closet + Vector3.new(8.6, 0, 0), north },
	}
	for _, info in figures do
		task.spawn(function()
			local ok, err = pcall(figure, info[1], info[2], info[3], info[4], info[5] or west)
			if not ok then
				warn("진열 생성 실패:", err)
			end
		end)
	end
end

return Lobby
