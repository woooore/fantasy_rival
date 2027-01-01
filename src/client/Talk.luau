-- 모험의 대화창. 마을 사람의 말을 한 줄씩 넘기고, 마지막 줄에서 퀘스트를 맡거나 보상을 받습니다
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Ui = require(script.Parent.Ui)
local Remote = ReplicatedStorage.Remotes.Lobby
local LEFT, TOP = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top

local Talk = {}
Talk.open = false -- 열려 있는 동안 마우스를 풀고 공격을 막습니다
local info, index = nil, 1

local frame = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.fromOffset(860, 216),
	BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.06, BorderSizePixel = 0, Visible = false, Active = true,
}, Ui.screen("Talk", 8))
Ui.round(frame, 16)
Ui.panel(frame)
Ui.make("UIStroke", { Color = Ui.GOLD, Thickness = 2 }, frame)
local name = Ui.text(frame, { Position = UDim2.fromOffset(28, 16), Size = UDim2.fromOffset(420, 30), TextSize = 23, Font = Enum.Font.GothamBlack, TextColor3 = Ui.GOLD, TextXAlignment = LEFT, RichText = true })
local quest = Ui.text(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 18), Size = UDim2.fromOffset(380, 26), TextSize = 16, TextColor3 = Ui.MUTED, TextXAlignment = Enum.TextXAlignment.Right })
local words = Ui.text(frame, { Position = UDim2.fromOffset(28, 56), Size = UDim2.new(1, -56, 0, 88), TextSize = 20, Font = Enum.Font.GothamMedium, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = TOP })

local function finish()
	Talk.open = false
	frame.Visible = false
	info = nil
	-- 대화를 닫은 R이 말 걸기로 또 눌리지 않게 조금 뒤에 켭니다
	task.delay(0.4, function()
		if not Talk.open then
			ProximityPromptService.Enabled = true
		end
	end)
end

local function show()
	words.Text = Ui.t(info.lines[index])
end

local function advance()
	if not info then
		return
	elseif index < #info.lines then
		index += 1
		show()
	else
		if info.act then
			Remote:FireServer("TalkAnswer")
		end
		finish()
	end
end

local main = Ui.button(frame, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -18), Size = UDim2.fromOffset(300, 48), TextSize = 19 }, advance)
local later = Ui.button(frame, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -336, 1, -18), Size = UDim2.fromOffset(130, 48), Text = "나중에", TextSize = 17, BackgroundColor3 = Ui.LINE, TextColor3 = Ui.PAPER }, finish)

function Talk.show(value)
	info, index = value, 1
	Talk.open = true
	ProximityPromptService.Enabled = false -- 대화 중에 다른 말 걸기 표시가 겹치지 않게
	name.Text = Ui.t(value.name .. '  <font size="15" color="#A59EAA">' .. value.role .. "</font>")
	quest.Text = Ui.t(value.title or "")
	show()
end

UserInputService.InputBegan:Connect(function(input, processed)
	if Talk.open and not processed and (input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.ButtonX) then
		advance()
	end
end)

function Talk.update(playing: boolean, menuOpen: boolean)
	if Talk.open and not playing then
		finish() -- 대화 중에 쓰러지거나 나갔을 때
	end
	frame.Visible = Talk.open and not menuOpen
	if info then
		local last = index == #info.lines
		main.Text = Ui.t((if last then info.button or "닫기" else "다음") .. (if Ui.touch then "" else "  (R)"))
		later.Visible = last and info.act ~= nil
	end
end

return Talk
