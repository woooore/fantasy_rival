-- 과녁 연습과 봇전 화면. 대기실에서 시작할 때, 연습 중 메뉴(M)를 열 때, 쓰러졌을 때 모두 이 화면을 씁니다
-- 휴대폰에서도 잘 보이게 한 번에 조금씩 고릅니다: 1단계 직업과 봇 난이도, 2단계 맵 (과녁 연습은 직업만)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)
local Remote = ReplicatedStorage.Remotes.Lobby

local INK, PAPER, GOLD, MUTED, LINE = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED, Ui.LINE
local CARD = Color3.fromRGB(38, 35, 47)
local LEFT = Enum.TextXAlignment.Left
local WIDTH, MARGIN, GAP = 720, 28, 12
local INSIDE = WIDTH - MARGIN * 2

local Panel = {}
-- Menu에서 연결합니다
Panel.onPick = function(_class: string) end
Panel.onClose = function() end
local foe, mine, level, map = "Bot", "Warrior", "Easy", "Random"
-- 공개 예정 직업은 여기서만 고르고, 대결과 모험에서 쓰는 직업(Menu의 picked)은 그대로 둡니다
local preview: string? = nil
local lastPicked: string? = nil
local step = 1
local down, shown = false, false

local frame = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WIDTH, 404), BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true }, Ui.screen("Practice", 6))
Ui.round(frame, 16)
Ui.panel(frame)
local title = Ui.text(frame, { Position = UDim2.fromOffset(MARGIN, 18), Size = UDim2.fromOffset(500, 40), TextSize = 29, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = LEFT })
local close = Ui.button(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -MARGIN, 0, 18), Size = UDim2.fromOffset(112, 42), TextSize = 18, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Panel.onClose()
end)

-- 단계마다 한 묶음씩 보여 줍니다
local function page(): Frame
	return Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, frame)
end
local first, second = page(), page()
local function label(parent: Instance, y: number, words: string): TextLabel
	return Ui.text(parent, { Position = UDim2.fromOffset(MARGIN, y), Size = UDim2.fromOffset(INSIDE, 24), Text = words, TextSize = 18, TextColor3 = MUTED, TextXAlignment = LEFT })
end
-- 하나만 고르는 단추들. columns개마다 줄을 바꿉니다
local function choices(parent: Instance, y: number, height: number, columns: number, list: { { string } }, onClick: (id: string) -> ())
	local each = (INSIDE - GAP * (columns - 1)) / columns
	local buttons = {}
	for i, item in list do
		buttons[item[1]] = Ui.button(parent, {
			Position = UDim2.fromOffset(MARGIN + ((i - 1) % columns) * (each + GAP), y + ((i - 1) // columns) * (height + GAP)),
			Size = UDim2.fromOffset(each, height), Text = item[2], TextSize = 24,
		}, function()
			onClick(item[1])
		end)
	end
	return buttons
end
local function paint(buttons: { [string]: TextButton }, chosen: string)
	for id, button in buttons do
		button.BackgroundColor3 = if id == chosen then GOLD else CARD
		button.TextColor3 = if id == chosen then INK else PAPER
	end
end

---------------------------------------------------------------- 1단계: 직업과 봇 난이도
local classes, levels, maps = {}, {}, { { "Random", "무작위" } }
for _, id in Config.PracticeOrder do
	table.insert(classes, { id, Config.Classes[id].Name })
end
for _, id in Config.BotOrder do
	table.insert(levels, { id, Config.Bots[id].Name })
end
for _, id in Config.MapOrder do
	table.insert(maps, { id, Config.Maps[id].Name })
end
label(first, 74, "내 직업")
local classButtons = choices(first, 104, 76, #classes, classes, function(id)
	if Config.Classes[id].Soon then
		preview = id
	else
		preview = nil
		Panel.onPick(id)
	end
end)
for id, item in classButtons do
	if Config.Classes[id].Soon then
		Ui.soon(item)
	end
end
local bots = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, first)
local levelLabel = label(bots, 196, "봇 난이도")
local levelButtons = choices(bots, 226, 76, 3, levels, function(id)
	level = id
end)
local hint = Ui.text(first, { Position = UDim2.fromOffset(MARGIN, 200), Size = UDim2.fromOffset(INSIDE, 90), TextSize = 19, Font = Enum.Font.GothamMedium, TextColor3 = MUTED, TextWrapped = true, Text = "과녁은 반격하지 않아요.\n가운데 금색을 맞히면 피해가 더 커요." })

---------------------------------------------------------------- 2단계: 맵
label(second, 74, "어디서 싸울까요?")
local mapButtons = choices(second, 104, 93, 3, maps, function(id)
	map = id
end)

---------------------------------------------------------------- 아래 단추
local function go()
	Remote:FireServer("Practice", { foe = foe, level = level, class = mine, map = map })
	Panel.onClose()
end
local function bottom(words: string, onClick: () -> ()): TextButton
	return Ui.button(frame, { Text = words, TextSize = 20, BackgroundColor3 = LINE, TextColor3 = PAPER }, onClick)
end
local leave = bottom("대기실로", function()
	Remote:FireServer("Leave")
	Panel.onClose()
end)
local back = bottom("이전", function()
	step = 1
end)
local toMap = bottom("맵 바꾸기", function()
	step = 2
end)
local main = bottom("", function()
	if foe == "Bot" and step == 1 and not Panel.playing then
		step = 2
	else
		go()
	end
end)
main.BackgroundColor3, main.TextColor3 = GOLD, INK
Ui.size(main, 25)
Panel.playing = false

-- 보이는 단추를 왼쪽부터 놓고, 마지막 단추가 남은 자리를 모두 씁니다
local function arrange(...: TextButton)
	for _, button in { leave, back, toMap, main } do
		button.Visible = false
	end
	local list = { ... }
	local x = MARGIN
	for i, button in list do
		local width = if i == #list then WIDTH - MARGIN - x else 150
		button.Position = UDim2.fromOffset(x, 318)
		button.Size = UDim2.fromOffset(width, 64)
		button.Visible = true
		x += width + GAP
	end
end

-- 쓰러졌을 때는 스페이스(패드는 A)만 눌러도 바로 다시 합니다
UserInputService.InputBegan:Connect(function(input)
	if down and frame.Visible and not UserInputService:GetFocusedTextBox()
		and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) then
		go()
	end
end)

-- mode: "Bot" 또는 "Target"
function Panel.update(visible: boolean, inMatch: boolean, isDown: boolean, picked: string, mode: string?)
	frame.Visible = visible
	if visible and (not shown or isDown ~= down) then
		step = 1 -- 새로 열 때마다 처음부터
	end
	shown, down = visible, isDown
	if not visible then
		return
	end
	foe = if mode == "Target" then "Target" else "Bot"
	if picked ~= lastPicked then
		preview, lastPicked = nil, picked -- 다른 화면에서 직업을 바꿨으면 그 직업을 따릅니다
	end
	mine = preview or picked
	Panel.playing = inMatch
	local versusBot = foe == "Bot"
	first.Visible, second.Visible = step == 1, step == 2
	bots.Visible, hint.Visible = versusBot, not versusBot
	title.Text = Ui.t(if step == 2 then "맵 고르기" elseif isDown then "쓰러졌어요! 다시 할까요?" elseif versusBot then "봇전" else "과녁 연습")
	levelLabel.Text = Ui.t("봇 난이도 (" .. Config.Bots[level].Desc .. ")")
	paint(classButtons, mine)
	paint(levelButtons, level)
	paint(mapButtons, map)
	close.Visible = not isDown
	close.Text = Ui.t(if inMatch then "계속하기" else "닫기")

	if step == 2 then
		main.Text = Ui.t(if inMatch then "이 맵에서 하기" else "시작")
		arrange(back, main)
	elseif inMatch then
		main.Text = Ui.t(if not isDown then "이대로 바꾸기" elseif Ui.touch then "다시 하기" else "다시 하기 (스페이스)")
		if versusBot then
			arrange(leave, toMap, main)
		else
			arrange(leave, main)
		end
	else
		main.Text = Ui.t(if versusBot then "다음" else "시작")
		arrange(main)
	end
end

return Panel
