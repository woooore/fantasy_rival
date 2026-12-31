-- 대기실 메뉴: 모드 선택(PVP·모험·연습), 직업 선택, 상점, 하루 1판 무료 스킨 체험 배너, 공용 대기열 합류
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Adventure = require(script.Parent.AdventurePanel)
local Draw = require(script.Parent.Draw)
local Loading = require(script.Parent.Loading)
local Practice = require(script.Parent.PracticePanel)
local Pvp = require(script.Parent.PvpPanel)
local Shop = require(script.Parent.Shop)
local SkillInfo = require(script.Parent.SkillInfo)
local Talk = require(script.Parent.Talk)
local Ui = require(script.Parent.Ui)
local VotePanel = require(script.Parent.VotePanel)
local Remote = ReplicatedStorage.Remotes.Lobby
local player = Players.LocalPlayer

local make, round, text, button = Ui.make, Ui.round, Ui.text, Ui.button
local INK, PAPER, GOLD, MUTED, LINE = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED, Ui.LINE
local PINK = Color3.fromRGB(240, 88, 165)
local GREEN = Color3.fromRGB(115, 190, 125)
local LEFT, TOP = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top

local Menu = {}
Menu.paused = false
local open: string? = nil -- "PVP" | "Adventure" | "Practice" | "Class" | "Closet" | "Shop" | "Draw"
local picked = "Warrior"

local gui = Ui.screen("Menu", 5)

---------------------------------------------------------------- 알림
local toast = text(Ui.screen("Toast", 20), {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 90), Size = UDim2.fromOffset(500, 44), ZIndex = 20,
	BackgroundTransparency = 1, BackgroundColor3 = INK, TextTransparency = 1,
})
round(toast, 10)
Ui.scaled(toast)
local toastId = 0
function Menu.toast(message: string)
	toastId += 1
	local id = toastId
	toast.Text = message
	toast.TextTransparency, toast.BackgroundTransparency = 0, 0.1
	task.delay(2.4, function()
		if id == toastId then
			TweenService:Create(toast, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		end
	end)
end

---------------------------------------------------------------- 대기실 기본 화면
local home = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
local purse = text(home, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 64), Size = UDim2.fromOffset(220, 44),
	BackgroundTransparency = 0.15, BackgroundColor3 = INK, TextColor3 = GOLD, TextSize = 20, Font = Enum.Font.GothamBlack,
})
round(purse, 10)
Ui.scaled(purse)

local side = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 20, 0.5, 0), Size = UDim2.fromOffset(170, 450), BackgroundTransparency = 1 }, home)
Ui.scaled(side)
local function show(screen: string?)
	open = screen
end
local MENU_ITEMS = {
	{ "PVP", "플레이어와의 대결" },
	{ "Adventure", "솔로 모험" },
	{ "Practice", "혼자 연습" },
	{ "Class", "직업" },
	{ "Closet", "내 옷장" },
	{ "Shop", "상점" },
	{ "Draw", "뽑기" },
}
for i, item in MENU_ITEMS do
	button(side, {
		Position = UDim2.fromOffset(0, (i - 1) * 64), Size = UDim2.fromOffset(170, 54), Text = item[2], TextSize = 18,
		BackgroundColor3 = if i == 1 then GOLD elseif i == 2 then Color3.fromRGB(130, 88, 215) else INK,
		TextColor3 = if i == 1 then INK else PAPER,
		BackgroundTransparency = if i <= 2 then 0 else 0.15,
	}, function()
		show(if open == item[1] then nil else item[1])
	end)
end

-- 내가 PVP 상대를 찾는 중일 때 상단 바
local queueBar = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20), Size = UDim2.fromOffset(640, 58), BackgroundColor3 = INK, BackgroundTransparency = 0.1, BorderSizePixel = 0 }, home)
round(queueBar, 10)
Ui.scaled(queueBar)
local queueText = text(queueBar, { Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -310, 1, 0), TextXAlignment = LEFT })
button(queueBar, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(80, 38), Text = "취소", TextSize = 17, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Remote:FireServer("CancelQueue")
end)
local fillButton = button(queueBar, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -98, 0.5, 0), Size = UDim2.fromOffset(180, 38), Text = "봇으로 채워 시작", TextSize = 16 }, function()
	Remote:FireServer("FillBots")
end)

-- 같은 대기실의 다른 플레이어가 PVP 대기 중일 때 바로 합류할 수 있는 공용 알림 바
local publicBar = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20), Size = UDim2.fromOffset(620, 52), BackgroundColor3 = INK, BackgroundTransparency = 0.12, BorderSizePixel = 0, Visible = false }, home)
round(publicBar, 10)
Ui.scaled(publicBar)
make("UIStroke", { Color = GOLD, Thickness = 1.5, Transparency = 0.3 }, publicBar)
local publicText = text(publicBar, { Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -160, 1, 0), TextSize = 16, TextColor3 = GOLD, TextXAlignment = LEFT })
button(publicBar, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(128, 36), Text = "함께 줄서기!", TextSize = 16 }, function()
	local openSize = ReplicatedStorage:GetAttribute("OpenQueueSize")
	if openSize then
		Remote:FireServer("Queue", openSize)
	end
end)

---------------------------------------------------------------- 직업 카드 (대기실, 라운드 사이에 공용)
local classPanel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromOffset(912, 600), BackgroundTransparency = 1, Visible = false }, gui)
Ui.scaled(classPanel)
local classTitle = text(classPanel, { Size = UDim2.new(1, 0, 0, 38), TextSize = 30, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.5 })
local strokes = {}
local function paint()
	for id, stroke in strokes do
		stroke.Color = if id == picked then GOLD else LINE
		stroke.Thickness = if id == picked then 3 else 1
	end
end
local function pick(id: string)
	picked = id
	Remote:FireServer("Pick", id)
	paint()
end
for i, id in Config.Order do
	local class = Config.Classes[id]
	local card = make("TextButton", {
		Position = UDim2.fromOffset((i - 1) * 231, 48), Size = UDim2.fromOffset(219, 418),
		BackgroundColor3 = INK, BackgroundTransparency = 0.06, Text = "", BorderSizePixel = 0,
	}, classPanel)
	round(card, 12)
	strokes[id] = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
	round(make("Frame", { Position = UDim2.fromOffset(16, 18), Size = UDim2.fromOffset(36, 6), BackgroundColor3 = class.Color, BorderSizePixel = 0 }, card), 3)
	text(card, { Position = UDim2.fromOffset(16, 32), Size = UDim2.fromOffset(100, 36), Text = class.Name, TextSize = 30, Font = Enum.Font.GothamBlack, TextXAlignment = LEFT })
	text(card, { Position = UDim2.fromOffset(16, 72), Size = UDim2.fromOffset(187, 50), Text = class.Desc, TextSize = 13, Font = Enum.Font.Gotham, TextWrapped = true, TextColor3 = MUTED, TextXAlignment = LEFT, TextYAlignment = TOP })
	text(card, { Position = UDim2.fromOffset(110, 38), Size = UDim2.fromOffset(93, 26), Text = "체력 " .. class.Health, TextSize = 17, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right })
	SkillInfo.new(card, 16, 128, 187, 0, 72)(id)
	card.Activated:Connect(function()
		pick(id)
	end)
end
paint()

-- 직업 선택 중 바로 누를 수 있는 하루 1판 유료 스킨 무료 체험 버튼
local trialBanner = button(classPanel, {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 478), Size = UDim2.fromOffset(560, 44),
	TextSize = 16, BackgroundColor3 = PINK, TextColor3 = Color3.new(1, 1, 1),
}, function()
	local rec = Items.TrialDefaults[picked]
	if rec then
		Remote:FireServer("Trial", rec)
	end
end)

local startButton = button(classPanel, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(300, 62), Text = "확인", TextSize = 25 }, function()
	Remote:FireServer("Pick", picked)
	show(nil)
end)
local closeClass = button(classPanel, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(84, 38), Text = "닫기", TextSize = 16, BackgroundColor3 = INK, TextColor3 = PAPER }, function()
	show(nil)
end)

Shop.close = function()
	show(nil)
end
Shop.onPickClass = pick
Draw.close = Shop.close
Shop.gems = function()
	show("Draw")
end
Pvp.onClose = Shop.close
Pvp.toast = Menu.toast
Practice.onPick = pick
Practice.onClose = function()
	Menu.paused = false
	show(nil)
end
Adventure.onPick = pick
Adventure.onClose = function()
	Menu.paused = false
	show(nil)
end

---------------------------------------------------------------- 대전 중 메뉴
local pause = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(360, 230), BackgroundColor3 = INK, BackgroundTransparency = 0.05, BorderSizePixel = 0, Visible = false }, gui)
round(pause, 14)
Ui.scaled(pause)
local pauseText = text(pause, { Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -40, 0, 56), TextSize = 17, TextWrapped = true })
button(pause, { Position = UDim2.fromOffset(30, 84), Size = UDim2.new(1, -60, 0, 54), Text = "계속하기" }, function()
	Menu.paused = false
end)
button(pause, { Position = UDim2.fromOffset(30, 150), Size = UDim2.new(1, -60, 0, 54), Text = "대기실로 나가기", BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Menu.paused = false
	Remote:FireServer("Leave")
end)
local pauseButton = button(gui, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 64), Size = UDim2.fromOffset(120, 40), Text = if Ui.touch then "메뉴" else "메뉴 (M)", TextSize = 16, BackgroundColor3 = INK, BackgroundTransparency = 0.2, TextColor3 = PAPER }, function()
	Menu.toggle()
end)
Ui.scaled(pauseButton)

function Menu.toggle()
	if player:GetAttribute("MatchId") then
		Menu.paused = not Menu.paused
	end
end

---------------------------------------------------------------- 서버 신호와 갱신
Remote.OnClientEvent:Connect(function(action, value)
	if action == "Toast" then
		Menu.toast(value)
	elseif action == "Talk" then
		Talk.show(value)
	elseif action == "Drawn" then
		Draw.drawn(value)
	elseif action == "Invite" then
		Pvp.invited(value)
	elseif action == "TrialOffer" then
		if type(value) == "string" then
			Shop.showTrialOffer(value)
		end
	elseif action == "Open" then
		show(if value == "RPG" then "Adventure" else value)
	end
end)

function Menu.update(state: Instance?)
	Loading.update(state)
	VotePanel.update(state)

	local inMatch = player:GetAttribute("MatchId") ~= nil
	local phase = state and state:GetAttribute("Phase")
	local picking = phase == "Pick"
	if inMatch then
		open = nil
		Shop.hideOffer() -- 구매 제안이 다음 판 화면을 가리지 않게
	else
		Menu.paused = false
	end
	home.Visible = not inMatch
	purse.Text = (player:GetAttribute("Gold") or 0) .. " 골드  ·  " .. (player:GetAttribute("Gems") or 0) .. " 보석"
	local queued = player:GetAttribute("Queued")
	queueBar.Visible = queued ~= nil
	if queued then
		local size = player:GetAttribute("QueueSize") or 1
		queueText.Text = (if size == "FFA" then "개인전 참가자를 모으는 중  " else "대전 상대를 찾는 중 (" .. size .. " 대 " .. size .. ")  ") .. math.max(0, math.floor(Workspace:GetServerTimeNow() - queued)) .. "초"
		fillButton.Visible = size ~= 1 and Pvp.isLeader()
	end
	local openNotice = ReplicatedStorage:GetAttribute("QueueNotice")
	publicBar.Visible = not inMatch and queued == nil and open == nil and type(openNotice) == "string" and openNotice ~= ""
	if publicBar.Visible then
		publicText.Text = "🔥 " .. (openNotice :: string)
	end

	side.Visible = open == nil
	-- 개인전에서 쓰러지면 다시 나올 때까지 직업을 바꿀 수 있습니다
	local respawnAt = if phase == "Fight" then player:GetAttribute("RespawnAt") else nil
	classPanel.Visible = picking or respawnAt ~= nil or open == "Class"
	classTitle.Text = if picking then ""
		elseif respawnAt then math.max(0, math.ceil(respawnAt - Workspace:GetServerTimeNow())) .. "초 뒤에 다시 나와요. 직업을 바꿀 수 있어요"
		else "직업 선택"
	startButton.Visible = open == "Class"
	closeClass.Visible = open == "Class"
	if classPanel.Visible then
		local recId = Items.TrialDefaults[picked]
		local recItem = recId and Items.ById[recId]
		local trialUsed = (player:GetAttribute("TrialDay") or 0) >= os.time() // 86400
		local activeTrial = player:GetAttribute("TrialItem")
		trialBanner.Visible = recItem ~= nil and not trialUsed
		if recItem then
			local on = activeTrial == recItem.Id
			trialBanner.Text = if on
				then "🎁 [" .. recItem.Name .. "] 1판 무료 체험 장착 중! (누르면 해제)"
				else "🎁 오늘 1판 무료 체험 가능: [" .. recItem.Name .. "] 착용하고 싸우기!"
			trialBanner.BackgroundColor3 = if on then GREEN else PINK
		end
	end

	if open == "Shop" or open == "Closet" then
		Shop.open(picked, open == "Closet")
	else
		Shop.hide()
	end
	Shop.update()
	Draw.update(open == "Draw")
	Pvp.update(open == "PVP", inMatch)

	local mode = state and state:GetAttribute("Mode")
	local practice = mode == "Practice"
	local adventure = mode == "Adventure"
	local down = phase == "Down"
	Practice.update(open == "Practice" or (practice and (Menu.paused or down)), inMatch, practice and down, picked)
	Adventure.update(open == "Adventure" or (adventure and Menu.paused), inMatch, adventure and down, picked, if adventure and state then state:GetAttribute("Class") else nil)
	Talk.update(adventure and phase == "Fight", Menu.paused)

	pause.Visible = Menu.paused and not practice and not adventure
	pauseButton.Visible = inMatch and not Menu.paused and not down and phase ~= "Vote" and phase ~= "Loading"
	if pause.Visible then
		pauseText.Text = if mode == "FFA" then "지금 나가면 순위 보상을 받지 못해요" elseif state and (state:GetAttribute("Size") or 1) > 1 then "지금 나가면 우리 팀이 불리해져요" else "지금 나가면 상대가 승리해요"
	end
end

return Menu
