-- 솔로 모험 화면: 직업별 이야기와 퀘스트 목록, 전직으로 배우는 기술, 쓰러졌을 때 부활
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AdventureConfig = require(ReplicatedStorage.Shared.AdventureConfig)
local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)
local Remote = ReplicatedStorage.Remotes.Lobby
local player = Players.LocalPlayer

local make, round, text, button = Ui.make, Ui.round, Ui.text, Ui.button
local INK, PAPER, GOLD, MUTED, LINE = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED, Ui.LINE
local CARD = Color3.fromRGB(38, 35, 47)
local GREEN = Color3.fromRGB(115, 195, 125)
local GEM = Color3.fromRGB(110, 205, 255)
local PINK = Color3.fromRGB(240, 88, 165)
local LEFT, RIGHT, TOP = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextYAlignment.Top

local Panel = {}
Panel.onPick = function(_class: string) end
Panel.onClose = function() end

local pickedClass = "Warrior"

local frame = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(980, 616),
	BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true,
}, Ui.screen("Adventure", 6))
round(frame, 14)
Ui.scaled(frame)

text(frame, { Position = UDim2.fromOffset(28, 16), Size = UDim2.fromOffset(520, 38), Text = "솔로 모험 · 달빛 마을", TextSize = 27, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = LEFT })
local purse = text(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -124, 0, 18), Size = UDim2.fromOffset(280, 36), TextSize = 18, TextColor3 = GOLD, TextXAlignment = RIGHT })
local topClose = button(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 18), Size = UDim2.fromOffset(84, 38), TextSize = 16, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Panel.onClose()
end)

---------------------------------------------------------------- 직업
local classButtons = {}
for i, id in Config.Order do
	classButtons[id] = button(frame, {
		Position = UDim2.fromOffset(28 + (i - 1) * 116, 66), Size = UDim2.fromOffset(108, 42), Text = Config.Classes[id].Name, TextSize = 18,
	}, function()
		Panel.onPick(id)
	end)
end
local levelText = text(frame, { Position = UDim2.fromOffset(508, 66), Size = UDim2.fromOffset(444, 42), TextSize = 16, TextXAlignment = RIGHT })

---------------------------------------------------------------- 왼쪽: 이야기와 전직 기술
local storyCard = make("Frame", { Position = UDim2.fromOffset(28, 122), Size = UDim2.fromOffset(456, 104), BackgroundColor3 = CARD, BorderSizePixel = 0 }, frame)
round(storyCard, 12)
local story = text(storyCard, { Position = UDim2.fromOffset(18, 14), Size = UDim2.new(1, -36, 1, -28), TextSize = 16, Font = Enum.Font.GothamMedium, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = TOP })

local function skillCard(y: number)
	local card = make("Frame", { Position = UDim2.fromOffset(28, y), Size = UDim2.fromOffset(456, 116), BackgroundColor3 = CARD, BorderSizePixel = 0 }, frame)
	round(card, 12)
	return {
		job = text(card, { Position = UDim2.fromOffset(18, 12), Size = UDim2.fromOffset(300, 20), TextSize = 14, TextColor3 = MUTED, TextXAlignment = LEFT }),
		state = text(card, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 12), Size = UDim2.fromOffset(130, 20), TextSize = 14, TextXAlignment = RIGHT }),
		name = text(card, { Position = UDim2.fromOffset(18, 36), Size = UDim2.new(1, -36, 0, 24), TextSize = 19, TextColor3 = GOLD, TextXAlignment = LEFT }),
		desc = text(card, { Position = UDim2.fromOffset(18, 64), Size = UDim2.new(1, -36, 0, 44), TextSize = 14, Font = Enum.Font.Gotham, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = TOP }),
	}
end
local moveCard, awakeCard = skillCard(238), skillCard(366)
text(frame, { Position = UDim2.fromOffset(28, 490), Size = UDim2.fromOffset(456, 22), Text = "모험에서 배운 기술과 레벨은 플레이어와의 대결에는 쓰이지 않아요", TextSize = 13, TextColor3 = MUTED, TextXAlignment = LEFT })

local trialButton = button(frame, {
	Position = UDim2.fromOffset(28, 532), Size = UDim2.fromOffset(222, 58), TextSize = 14, TextWrapped = true, BackgroundColor3 = PINK, TextColor3 = Color3.new(1, 1, 1),
}, function()
	Remote:FireServer("AwakeTrial")
end)
local instantButton = button(frame, {
	Position = UDim2.fromOffset(262, 532), Size = UDim2.fromOffset(222, 58), TextSize = 14, TextWrapped = true, BackgroundColor3 = GEM, TextColor3 = INK,
	Text = "보석 " .. AdventureConfig.InstantAwakeGems .. "개로\n두 기술 바로 배우기",
}, function()
	Remote:FireServer("BuyAwake", pickedClass)
end)

---------------------------------------------------------------- 오른쪽: 퀘스트 목록. 아직 안 한 이야기는 가려 둡니다
text(frame, { Position = UDim2.fromOffset(508, 120), Size = UDim2.fromOffset(444, 24), Text = "이야기", TextSize = 17, TextColor3 = GOLD, TextXAlignment = LEFT })
local rows = {}
for i = 1, #AdventureConfig.Classes.Warrior.Quests do
	local row = make("Frame", { Position = UDim2.fromOffset(508, 150 + (i - 1) * 46), Size = UDim2.fromOffset(444, 40), BackgroundColor3 = CARD, BorderSizePixel = 0 }, frame)
	round(row, 9)
	rows[i] = {
		stroke = make("UIStroke", { Color = GOLD, Thickness = 2, Enabled = false }, row),
		name = text(row, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -170, 1, 0), TextSize = 16, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd }),
		note = text(row, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 0), Size = UDim2.new(0, 140, 1, 0), TextSize = 14, TextColor3 = MUTED, TextXAlignment = RIGHT }),
	}
end

local startButton = button(frame, { Position = UDim2.fromOffset(508, 532), TextSize = 22 }, function()
	Remote:FireServer("Adventure", { class = pickedClass })
	Panel.onClose()
end)
local leaveButton = button(frame, { Position = UDim2.fromOffset(808, 532), Size = UDim2.fromOffset(144, 58), Text = "대기실로", TextSize = 18, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Remote:FireServer("Leave")
	Panel.onClose()
end)

---------------------------------------------------------------- 쓰러졌을 때
local downFrame = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(460, 306),
	BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true,
}, Ui.screen("AdventureDown", 10))
round(downFrame, 16)
Ui.scaled(downFrame)
make("UIStroke", { Color = GOLD, Thickness = 2 }, downFrame)
text(downFrame, { Position = UDim2.fromOffset(24, 18), Size = UDim2.new(1, -48, 0, 36), Text = "쓰러졌어요!", TextSize = 25, Font = Enum.Font.GothamBlack, TextColor3 = GOLD })
text(downFrame, { Position = UDim2.fromOffset(24, 56), Size = UDim2.new(1, -48, 0, 40), Text = "퀘스트 진행은 그대로 남아 있어요. 마을에서 깨어나면 싸우던 보스는 체력을 회복해요.", TextSize = 14, Font = Enum.Font.Gotham, TextColor3 = MUTED, TextWrapped = true })
local function reviveButton(x: number, y: number, width: number, words: string, how: string, color: Color3)
	button(downFrame, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, 54), TextSize = 17, BackgroundColor3 = color, TextColor3 = INK, Text = words }, function()
		Remote:FireServer("AdventureRevive", how)
	end)
end
reviveButton(28, 106, 404, "마을에서 깨어나기 (무료)", "Village", PAPER)
reviveButton(28, 170, 196, "여기서 부활  보석 " .. AdventureConfig.ReviveGems, "Gems", GEM)
reviveButton(236, 170, 196, "여기서 부활  " .. AdventureConfig.ReviveGold .. "골드", "Gold", GOLD)
button(downFrame, { Position = UDim2.fromOffset(28, 236), Size = UDim2.fromOffset(404, 48), TextSize = 17, BackgroundColor3 = LINE, TextColor3 = PAPER, Text = "대기실로 나가기" }, function()
	Remote:FireServer("Leave")
end)

local function readStats()
	local ok, data = pcall(function()
		return HttpService:JSONDecode(player:GetAttribute("Adventure") or "{}")
	end)
	local classes = if ok and type(data) == "table" then data.classes else nil
	return classes and classes[pickedClass] or { exp = 0, step = 1, active = false, have = {} }
end

-- playing: 지금 모험에서 하고 있는 직업 (모험 중이 아니면 nil)
function Panel.update(visible: boolean, inMatch: boolean, isDown: boolean, currentPick: string, playing: string?)
	downFrame.Visible = isDown
	frame.Visible = visible and not isDown
	if not frame.Visible then
		return
	end
	pickedClass = currentPick
	local stats = readStats()
	local cfg = AdventureConfig.Classes[pickedClass]
	local level = AdventureConfig.levelOf(stats.exp)
	local job = AdventureConfig.jobOf(pickedClass, stats.step)

	topClose.Text = if inMatch then "계속하기" else "닫기"
	leaveButton.Visible = inMatch
	startButton.Size = UDim2.fromOffset(if inMatch then 290 else 444, 58)
	startButton.Text = if not inMatch then "마을로 가기" elseif playing ~= pickedClass then "이 직업으로 바꾸기" else "마을 광장으로 돌아가기"
	purse.Text = "골드 " .. (player:GetAttribute("Gold") or 0) .. "   보석 " .. (player:GetAttribute("Gems") or 0)
	levelText.Text = string.format("%s Lv.%d  (체력 +%d%%  공격력 +%d%%)", cfg.Jobs[job] or Config.Classes[pickedClass].Name, level, (level - 1) * 8, (level - 1) * 6)
	for id, item in classButtons do
		item.BackgroundColor3 = if id == pickedClass then GOLD else CARD
		item.TextColor3 = if id == pickedClass then INK else PAPER
	end
	story.Text = cfg.Story

	local trialOn = player:GetAttribute("AwakeTrialOn") == true
	local hasMove = stats.boughtAwake or stats.move or job >= 1
	local hasAwake = stats.boughtAwake or stats.awake or job >= 2
	for i, card in { moveCard, awakeCard } do
		local skill = if i == 1 then cfg.Move else cfg.Awake
		local has = if i == 1 then hasMove else hasAwake
		card.job.Text = i .. "차 전직: " .. cfg.Jobs[i]
		card.name.Text = skill.Name .. (if i == 1 then "  (F)" else "")
		card.desc.Text = skill.Desc
		card.state.Text = if has then "배웠어요 ✓" elseif trialOn then "체험 중" else "아직 못 배움"
		card.state.TextColor3 = if has then GREEN elseif trialOn then PINK else MUTED
	end

	for i, quest in cfg.Quests do
		local row = rows[i]
		local done, now = i < stats.step, i == stats.step
		row.stroke.Enabled = now
		row.name.Text = i .. ". " .. (if done or now then quest.Title else "???")
		row.name.TextColor3 = if done then GREEN elseif now then GOLD else MUTED
		row.note.Text = if done then "✓"
			elseif quest.Job then cfg.Jobs[quest.Job] .. " 전직"
			elseif quest.Final then "마지막 이야기"
			elseif now then (if stats.active then "진행 중" else "시작 전")
			else ""
	end

	local both = hasMove and hasAwake
	trialButton.Visible, instantButton.Visible = not both, not both
	local used = (player:GetAttribute("AwakeTrialDay") or 0) >= os.time() // 86400
	trialButton.Text = if trialOn then "체험 켜짐\n(누르면 해제)" elseif used then "오늘 체험은\n이미 썼어요" else "오늘 한 번 무료로\n두 기술 써 보기"
	trialButton.BackgroundColor3 = if trialOn then GREEN elseif used then LINE else PINK
end

return Panel
