-- 혼자 연습 화면. 대기실에서 시작할 때, 연습 중 메뉴(M)를 열 때, 쓰러졌을 때 모두 이 화면을 씁니다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local MapPicker = require(script.Parent.MapPicker)
local SkillInfo = require(script.Parent.SkillInfo)
local Ui = require(script.Parent.Ui)
local Remote = ReplicatedStorage.Remotes.Lobby

local INK, PAPER, GOLD, MUTED, LINE = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED, Ui.LINE
local CARD = Color3.fromRGB(38, 35, 47)
local LEFT = Enum.TextXAlignment.Left

local Panel = {}
-- Menu에서 연결합니다
Panel.onPick = function(_class: string) end
Panel.onClose = function() end
local foe, foeClass, mine, level = "Bot", "Random", "Warrior", "Easy"
local down = false

local frame = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(760, 674), BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true }, Ui.screen("Practice", 6))
Ui.round(frame, 14)
Ui.scaled(frame)
local title = Ui.text(frame, { Position = UDim2.fromOffset(28, 16), Size = UDim2.fromOffset(700, 38), TextSize = 28, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = LEFT })

local function label(y: number, words: string): TextLabel
	return Ui.text(frame, { Position = UDim2.fromOffset(28, y), Size = UDim2.fromOffset(700, 20), Text = words, TextSize = 15, TextColor3 = MUTED, TextXAlignment = LEFT })
end
-- 하나만 고르는 단추 줄
local function choices(y: number, height: number, list: { { string } }, onClick: (id: string) -> ())
	local row = Ui.make("Frame", { Position = UDim2.fromOffset(28, y), Size = UDim2.fromOffset(704, height), BackgroundTransparency = 1 }, frame)
	local each = (704 - 10 * (#list - 1)) / #list
	local buttons = {}
	for i, item in list do
		buttons[item[1]] = Ui.button(row, { Position = UDim2.fromOffset((i - 1) * (each + 10), 0), Size = UDim2.fromOffset(each, height), Text = item[2], TextSize = 18 }, function()
			onClick(item[1])
		end)
	end
	return row, buttons
end
local function paint(buttons: { [string]: TextButton }, chosen: string)
	for id, button in buttons do
		button.BackgroundColor3 = if id == chosen then GOLD else CARD
		button.TextColor3 = if id == chosen then INK else PAPER
	end
end

local classes, foes = {}, { { "Random", "무작위" } }
for _, id in Config.Order do
	table.insert(classes, { id, Config.Classes[id].Name })
	table.insert(foes, { id, Config.Classes[id].Name })
end
local _, foeButtons = choices(64, 52, { { "Bot", "봇과 싸우기" }, { "Target", "과녁 맞히기" } }, function(id)
	foe = id
end)
label(130, "내 직업 (아래는 기술 설명)")
local _, classButtons = choices(154, 46, classes, function(id)
	Panel.onPick(id)
end)
local describe = SkillInfo.new(frame, 28, 212, 164, 180, 0)
local levels = {}
for _, id in Config.BotOrder do
	table.insert(levels, { id, Config.Bots[id].Name })
end
local levelLabel = label(296, "봇 난이도")
local levelRow, levelButtons = choices(320, 48, levels, function(id)
	level = id
end)
local foeLabel = label(380, "봇 직업")
local foeRow, foeClassButtons = choices(404, 46, foes, function(id)
	foeClass = id
end)
local mapLabel = label(462, "맵")
local mapPicker = MapPicker.new(frame, 486, 704, 58, 28)
local mapRow = mapPicker.row
local hint = Ui.text(frame, { Position = UDim2.fromOffset(28, 324), Size = UDim2.fromOffset(704, 110), TextSize = 17, Font = Enum.Font.GothamMedium, TextColor3 = MUTED, TextWrapped = true, Text = "과녁 연습장으로 가요. 과녁은 반격하지 않고, 몇 개는 움직여요.\n궁수와 도적은 가운데 금색을 맞히면 피해가 더 커요." })

local function go()
	Remote:FireServer("Practice", { foe = foe, foeClass = foeClass, level = level, class = mine, map = mapPicker.get() })
	Panel.onClose()
end
local main = Ui.button(frame, { Position = UDim2.fromOffset(28, 586), Size = UDim2.fromOffset(300, 62), TextSize = 23 }, go)
local close = Ui.button(frame, { Position = UDim2.fromOffset(340, 586), Size = UDim2.fromOffset(190, 62), TextSize = 18, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Panel.onClose()
end)
local leave = Ui.button(frame, { Position = UDim2.fromOffset(542, 586), Size = UDim2.fromOffset(190, 62), Text = "대기실로 나가기", TextSize = 18, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Remote:FireServer("Leave")
	Panel.onClose()
end)

-- 쓰러졌을 때는 스페이스(패드는 A)만 눌러도 바로 다시 합니다
UserInputService.InputBegan:Connect(function(input)
	if down and frame.Visible and not UserInputService:GetFocusedTextBox()
		and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) then
		go()
	end
end)

function Panel.update(visible: boolean, inMatch: boolean, isDown: boolean, picked: string)
	frame.Visible = visible
	down = isDown
	if not visible then
		return
	end
	mine = picked
	title.Text = if isDown then "쓰러졌어요! 무엇으로 다시 할까요?" elseif inMatch then "연습 바꾸기" else "혼자 연습"
	paint(foeButtons, foe)
	paint(classButtons, mine)
	describe(mine)
	paint(foeClassButtons, foeClass)
	paint(levelButtons, level)
	levelLabel.Text = "봇 난이도 (" .. Config.Bots[level].Desc .. ")"
	local bots = foe == "Bot"
	levelLabel.Visible, levelRow.Visible = bots, bots
	foeLabel.Visible, foeRow.Visible, mapLabel.Visible, mapRow.Visible = bots, bots, bots, bots
	hint.Visible = not bots
	main.Text = if isDown then (if Ui.touch then "다시 하기" else "다시 하기 (스페이스)") elseif inMatch then "이대로 바꾸기" else "연습 시작"
	close.Text = if inMatch then "계속하기" else "닫기"
	close.Visible = not isDown
	leave.Visible = inMatch
end

return Panel
