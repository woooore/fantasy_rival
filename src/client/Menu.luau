-- 대기실 메뉴: 모드 선택, 직업 선택, 상점, 대전 중 나가기
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Draw = require(script.Parent.Draw)
local Practice = require(script.Parent.PracticePanel)
local Pvp = require(script.Parent.PvpPanel)
local Shop = require(script.Parent.Shop)
local Ui = require(script.Parent.Ui)
local Remote = ReplicatedStorage.Remotes.Lobby
local player = Players.LocalPlayer

local make, round, text, button = Ui.make, Ui.round, Ui.text, Ui.button
local INK, PAPER, GOLD, MUTED, LINE = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED, Ui.LINE
local LEFT, TOP = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top

local Menu = {}
Menu.paused = false -- 대전 중 메뉴를 열어 마우스가 풀린 상태
local open: string? = nil -- "PVP" | "Practice" | "Class" | "Closet" | "Shop" | "Draw"
local picked = "Warrior"

local gui = Ui.screen("Menu", 5)

---------------------------------------------------------------- 알림
local toast = text(Ui.screen("Toast", 20), {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 90), Size = UDim2.fromOffset(460, 44), ZIndex = 20,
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
	task.delay(2.2, function()
		if id == toastId then
			TweenService:Create(toast, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		end
	end)
end

---------------------------------------------------------------- 대기실 기본 화면
local home = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
local purse = text(home, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 64), Size = UDim2.fromOffset(170, 44),
	BackgroundTransparency = 0.15, BackgroundColor3 = INK, TextColor3 = GOLD, TextSize = 22, Font = Enum.Font.GothamBlack,
})
round(purse, 10)
Ui.scaled(purse)

local side = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 20, 0.5, 0), Size = UDim2.fromOffset(170, 396), BackgroundTransparency = 1 }, home)
Ui.scaled(side)
local function show(screen: string?)
	open = screen
end
for i, item in { { "PVP", "플레이어와 대전" }, { "Practice", "혼자 연습" }, { "Class", "직업" }, { "Closet", "내 옷장" }, { "Shop", "상점" }, { "Draw", "뽑기" } } do
	button(side, {
		Position = UDim2.fromOffset(0, (i - 1) * 66), Size = UDim2.fromOffset(170, 56), Text = item[2], TextSize = 18,
		BackgroundColor3 = if i == 1 then GOLD else INK, TextColor3 = if i == 1 then INK else PAPER, BackgroundTransparency = if i == 1 then 0 else 0.15,
	}, function()
		show(if open == item[1] then nil else item[1])
	end)
end

-- PVP 상대를 찾는 중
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

---------------------------------------------------------------- 직업 카드 (대기실, 라운드 사이에 공용)
local classPanel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(912, 466), BackgroundTransparency = 1, Visible = false }, gui)
Ui.scaled(classPanel)
local classTitle = text(classPanel, { Size = UDim2.new(1, 0, 0, 40), TextSize = 30, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.5 })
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
		Position = UDim2.fromOffset((i - 1) * 231, 54), Size = UDim2.fromOffset(219, 320),
		BackgroundColor3 = INK, BackgroundTransparency = 0.06, Text = "", BorderSizePixel = 0,
	}, classPanel)
	round(card, 12)
	strokes[id] = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
	round(make("Frame", { Position = UDim2.fromOffset(16, 18), Size = UDim2.fromOffset(36, 6), BackgroundColor3 = class.Color, BorderSizePixel = 0 }, card), 3)
	text(card, { Position = UDim2.fromOffset(16, 32), Size = UDim2.fromOffset(187, 36), Text = class.Name, TextSize = 30, Font = Enum.Font.GothamBlack, TextXAlignment = LEFT })
	text(card, { Position = UDim2.fromOffset(16, 72), Size = UDim2.fromOffset(187, 54), Text = class.Desc, TextSize = 14, Font = Enum.Font.Gotham, TextWrapped = true, TextColor3 = MUTED, TextXAlignment = LEFT, TextYAlignment = TOP })
	text(card, {
		Position = UDim2.fromOffset(16, 136), Size = UDim2.fromOffset(187, 174), TextSize = 15, LineHeight = 1.35, Font = Enum.Font.GothamMedium,
		TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = TOP,
		Text = table.concat({
			"체력  " .. class.Health, "",
			class.Slots.Primary.Name, class.Slots.Secondary.Name, class.Slots.Skill1.Name, class.Slots.Skill2.Name,
		}, "\n"),
	})
	card.Activated:Connect(function()
		pick(id)
	end)
end
paint()
local startButton = button(classPanel, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(300, 64), Text = "확인", TextSize = 25 }, function()
	Remote:FireServer("Pick", picked)
	show(nil)
end)
local closeClass = button(classPanel, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(84, 38), Text = "닫기", TextSize = 16, BackgroundColor3 = INK, TextColor3 = PAPER }, function()
	show(nil)
end)

Shop.close = function()
	show(nil)
end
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
	elseif action == "Drawn" then
		Draw.drawn(value)
	elseif action == "Invite" then
		Pvp.invited(value)
	elseif action == "Open" then
		if value == "RPG" then
			Menu.toast("모험은 아직 준비 중이에요")
		else
			show(value)
		end
	end
end)

function Menu.update(state: Instance?)
	local inMatch = player:GetAttribute("MatchId") ~= nil
	local picking = state ~= nil and state:GetAttribute("Phase") == "Pick"
	if inMatch then
		open = nil
	else
		Menu.paused = false
	end
	home.Visible = not inMatch
	purse.Text = (player:GetAttribute("Gold") or 0) .. " 골드"
	local queued = player:GetAttribute("Queued")
	queueBar.Visible = queued ~= nil
	if queued then
		local size = player:GetAttribute("QueueSize") or 1
		queueText.Text = "대전 상대를 찾는 중 (" .. size .. " 대 " .. size .. ")  " .. math.max(0, math.floor(Workspace:GetServerTimeNow() - queued)) .. "초"
		fillButton.Visible = size > 1 and Pvp.isLeader()
	end
	side.Visible = open == nil
	classPanel.Visible = picking or open == "Class"
	classTitle.Text = if picking then "" else "직업 선택"
	startButton.Visible = not picking
	closeClass.Visible = not picking
	if open == "Shop" or open == "Closet" then
		Shop.open(picked, open == "Closet")
	else
		Shop.hide()
	end
	Shop.update()
	Draw.update(open == "Draw")
	Pvp.update(open == "PVP", inMatch)
	local practice = state ~= nil and state:GetAttribute("Mode") == "Practice"
	local down = practice and (state :: Instance):GetAttribute("Phase") == "Down"
	Practice.update(open == "Practice" or (practice and (Menu.paused or down)), inMatch, down, picked)
	pause.Visible = Menu.paused and not practice
	pauseButton.Visible = inMatch and not Menu.paused and not down
	if pause.Visible then
		pauseText.Text = if state and (state:GetAttribute("Size") or 1) > 1 then "지금 나가면 우리 팀이 불리해져요" else "지금 나가면 상대가 승리해요"
	end
end

return Menu
