-- 솔로 모험(RPG) 화면: 직업별 퀘스트 진행도, 모험 전용 이동기(F)와 각성 스킬 성장, 챕터 선택, 쓰러졌을 때 즉시 부활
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
local LEFT = Enum.TextXAlignment.Left

local Panel = {}
Panel.onPick = function(_class: string) end
Panel.onClose = function() end

local pickedClass = "Warrior"
local chapterId = 1

local gui = Ui.screen("Adventure", 6)
local frame = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(980, 616),
	BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true,
}, gui)
round(frame, 14)
Ui.scaled(frame)

local title = text(frame, { Position = UDim2.fromOffset(28, 16), Size = UDim2.fromOffset(520, 38), Text = "솔로 모험 · 직업 퀘스트와 각성", TextSize = 27, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = LEFT })
local purse = text(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -124, 0, 18), Size = UDim2.fromOffset(280, 36), TextSize = 18, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right })
local topClose = button(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 18), Size = UDim2.fromOffset(84, 38), Text = "닫기", TextSize = 16, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Panel.onClose()
end)

---------------------------------------------------------------- 직업 탭
local classBtns = {}
for i, id in Config.Order do
	classBtns[id] = button(frame, {
		Position = UDim2.fromOffset(28 + (i - 1) * 114, 66), Size = UDim2.fromOffset(106, 42),
		Text = Config.Classes[id].Name, TextSize = 18,
	}, function()
		pickedClass = id
		Panel.onPick(id)
	end)
end
local levelBadge = text(frame, {
	Position = UDim2.fromOffset(492, 66), Size = UDim2.fromOffset(460, 42),
	TextSize = 16, TextColor3 = PAPER, TextXAlignment = Enum.TextXAlignment.Right,
})

---------------------------------------------------------------- 왼쪽: 직업 전용 모험 스킬 & 퀘스트 3단계
local skillCard = make("Frame", { Position = UDim2.fromOffset(28, 120), Size = UDim2.fromOffset(456, 178), BackgroundColor3 = CARD, BorderSizePixel = 0 }, frame)
round(skillCard, 12)
text(skillCard, { Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(424, 22), Text = "모험 전용 스킬 (PVP 밸런스에는 영향을 주지 않아요)", TextSize = 14, TextColor3 = MUTED, TextXAlignment = LEFT })
local moveTitle = text(skillCard, { Position = UDim2.fromOffset(16, 38), Size = UDim2.fromOffset(424, 24), TextSize = 18, TextColor3 = GOLD, TextXAlignment = LEFT })
local moveDesc = text(skillCard, { Position = UDim2.fromOffset(16, 62), Size = UDim2.fromOffset(424, 38), TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = PAPER, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top })
local awakeTitle = text(skillCard, { Position = UDim2.fromOffset(16, 104), Size = UDim2.fromOffset(424, 24), TextSize = 18, TextColor3 = GEM, TextXAlignment = LEFT })
local awakeDesc = text(skillCard, { Position = UDim2.fromOffset(16, 128), Size = UDim2.fromOffset(424, 42), TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = PAPER, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top })

text(frame, { Position = UDim2.fromOffset(28, 308), Size = UDim2.fromOffset(456, 24), Text = "직업 마스터리 퀘스트 (달성 시 영구 해금!)", TextSize = 16, TextColor3 = GOLD, TextXAlignment = LEFT })
local questRows = {}
for i = 1, 3 do
	local row = make("Frame", { Position = UDim2.fromOffset(28, 336 + (i - 1) * 62), Size = UDim2.fromOffset(456, 56), BackgroundColor3 = CARD, BorderSizePixel = 0 }, frame)
	round(row, 10)
	local qTitle = text(row, { Position = UDim2.fromOffset(14, 7), Size = UDim2.fromOffset(330, 22), TextSize = 15, TextXAlignment = LEFT })
	local qCount = text(row, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 7), Size = UDim2.fromOffset(100, 22), TextSize = 15, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right })
	local qReward = text(row, { Position = UDim2.fromOffset(14, 30), Size = UDim2.fromOffset(428, 20), TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = MUTED, TextXAlignment = LEFT })
	questRows[i] = { frame = row, title = qTitle, count = qCount, reward = qReward }
end

local trialAwakeBtn = button(frame, {
	Position = UDim2.fromOffset(28, 532), Size = UDim2.fromOffset(222, 58), TextSize = 14, TextWrapped = true,
	BackgroundColor3 = PINK, TextColor3 = Color3.new(1, 1, 1),
}, function()
	Remote:FireServer("AwakeTrial")
end)
local instantAwakeBtn = button(frame, {
	Position = UDim2.fromOffset(262, 532), Size = UDim2.fromOffset(222, 58), TextSize = 14, TextWrapped = true,
	BackgroundColor3 = GEM, TextColor3 = INK,
}, function()
	Remote:FireServer("BuyAwake", pickedClass)
end)

---------------------------------------------------------------- 오른쪽: 챕터 선택 & 출발
text(frame, { Position = UDim2.fromOffset(508, 120), Size = UDim2.fromOffset(444, 24), Text = "모험 챕터 선택", TextSize = 17, TextColor3 = GOLD, TextXAlignment = LEFT })
local chapterCards = {}
for i, ch in AdventureConfig.Chapters do
	local card = button(frame, {
		Position = UDim2.fromOffset(508, 150 + (i - 1) * 116), Size = UDim2.fromOffset(444, 106),
		BackgroundColor3 = CARD, Text = "", AutoButtonColor = true,
	}, function()
		chapterId = ch.Id
	end)
	round(card, 12)
	local stroke = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = LINE, Thickness = 2 }, card)
	local cName = text(card, { Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(290, 26), Text = ch.Name, TextSize = 20, Font = Enum.Font.GothamBlack, TextXAlignment = LEFT })
	local cRec = text(card, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12), Size = UDim2.fromOffset(130, 22), Text = ch.Recommended, TextSize = 14, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right })
	text(card, { Position = UDim2.fromOffset(16, 40), Size = UDim2.fromOffset(412, 34), Text = ch.Desc, TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = MUTED, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top })
	local cReward = text(card, { Position = UDim2.fromOffset(16, 76), Size = UDim2.fromOffset(412, 22), TextSize = 13, TextColor3 = GREEN, TextXAlignment = LEFT })
	chapterCards[i] = { stroke = stroke, name = cName, rec = cRec, reward = cReward }
end

local startBtn = button(frame, { Position = UDim2.fromOffset(508, 532), Size = UDim2.fromOffset(290, 58), Text = "모험 출발하기!", TextSize = 23 }, function()
	Remote:FireServer("Adventure", { chapter = chapterId, class = pickedClass })
	Panel.onClose()
end)
local leaveBtn = button(frame, { Position = UDim2.fromOffset(808, 532), Size = UDim2.fromOffset(144, 58), Text = "대기실로", TextSize = 18, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Remote:FireServer("Leave")
	Panel.onClose()
end)

---------------------------------------------------------------- 모험 중 쓰러졌을 때 즉시 부활 팝업
local downFrame = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(460, 310),
	BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true,
}, Ui.screen("AdventureDown", 10))
round(downFrame, 16)
Ui.scaled(downFrame)
make("UIStroke", { Color = GOLD, Thickness = 2 }, downFrame)
text(downFrame, { Position = UDim2.fromOffset(24, 18), Size = UDim2.new(1, -48, 0, 36), Text = "전투 불능! 바로 부활할까요?", TextSize = 23, Font = Enum.Font.GothamBlack, TextColor3 = GOLD })
text(downFrame, { Position = UDim2.fromOffset(24, 56), Size = UDim2.new(1, -48, 0, 40), Text = "시작 위치에서 부활해요. 보스와 남은 적의 체력을 그대로 유지한 채 이어서 싸웁니다!", TextSize = 14, Font = Enum.Font.Gotham, TextColor3 = MUTED, TextWrapped = true })
button(downFrame, {
	Position = UDim2.fromOffset(28, 108), Size = UDim2.fromOffset(196, 54), TextSize = 17, BackgroundColor3 = GEM, TextColor3 = INK,
	Text = "보석 " .. AdventureConfig.ReviveGems .. "개로 부활",
}, function()
	Remote:FireServer("AdventureRevive", true)
end)
button(downFrame, {
	Position = UDim2.fromOffset(236, 108), Size = UDim2.fromOffset(196, 54), TextSize = 17, BackgroundColor3 = GOLD, TextColor3 = INK,
	Text = AdventureConfig.ReviveGold .. " 골드로 부활",
}, function()
	Remote:FireServer("AdventureRevive", false)
end)
button(downFrame, {
	Position = UDim2.fromOffset(28, 174), Size = UDim2.new(1, -56, 0, 48), TextSize = 18, BackgroundColor3 = PAPER, TextColor3 = INK,
	Text = "1웨이브부터 다시 도전",
}, function()
	Remote:FireServer("Adventure", { chapter = chapterId, class = pickedClass })
end)
button(downFrame, {
	Position = UDim2.fromOffset(28, 232), Size = UDim2.new(1, -56, 0, 48), TextSize = 17, BackgroundColor3 = LINE, TextColor3 = PAPER,
	Text = "대기실로 나가기",
}, function()
	Remote:FireServer("Leave")
end)

local function readAdventureData()
	local ok, data = pcall(function()
		return HttpService:JSONDecode(player:GetAttribute("Adventure") or "{}")
	end)
	return if ok and type(data) == "table" then data else {}
end

function Panel.update(visible: boolean, inMatch: boolean, isDown: boolean, currentPick: string)
	downFrame.Visible = isDown
	frame.Visible = visible and not isDown
	if not frame.Visible then
		return
	end
	pickedClass = currentPick
	topClose.Text = if inMatch then "계속하기" else "닫기"
	leaveBtn.Visible = inMatch
	startBtn.Size = UDim2.fromOffset(if inMatch then 290 else 444, 58)
	startBtn.Text = if inMatch then "이 챕터 다시 시작" else "모험 출발하기!"

	local gold = player:GetAttribute("Gold") or 0
	local gems = player:GetAttribute("Gems") or 0
	purse.Text = "골드 " .. gold .. "   보석 " .. gems

	local adv = readAdventureData()
	local classes = adv.classes or {}
	local stats = classes[pickedClass] or { kills = 0, special = 0, bosses = 0, boughtAwake = false }
	local cfg = AdventureConfig.Classes[pickedClass]
	local lv = AdventureConfig.levelOf(stats.kills or 0)
	levelBadge.Text = string.format("%s 모험 Lv.%d  (체력 +%d%% · 공격력 +%d%%)", Config.Classes[pickedClass].Name, lv, (lv - 1) * 8, (lv - 1) * 6)

	for id, btn in classBtns do
		btn.BackgroundColor3 = if id == pickedClass then GOLD else CARD
		btn.TextColor3 = if id == pickedClass then INK else PAPER
	end

	local q1Done = stats.boughtAwake or (stats[cfg.Quests[1].Stat] or 0) >= cfg.Quests[1].Need
	local q2Done = stats.boughtAwake or (stats[cfg.Quests[2].Stat] or 0) >= cfg.Quests[2].Need
	local trialOn = player:GetAttribute("AwakeTrialOn") == true
	moveTitle.Text = "[F 이동기] " .. cfg.Move.Name .. (if q1Done then "  ✓ 해금됨" elseif trialOn then "  (🎁 1판 체험 중)" else "  🔒 1단계 퀘스트")
	moveTitle.TextColor3 = if q1Done then GREEN elseif trialOn then PINK else GOLD
	moveDesc.Text = cfg.Move.Desc
	awakeTitle.Text = "[각성 패시브] " .. cfg.Awake.Name .. (if q2Done then "  ✓ 해금됨" elseif trialOn then "  (🎁 1판 체험 중)" else "  🔒 2단계 퀘스트")
	awakeTitle.TextColor3 = if q2Done then GREEN elseif trialOn then PINK else GEM
	awakeDesc.Text = cfg.Awake.Desc

	for i, q in cfg.Quests do
		local row = questRows[i]
		local cur = stats[q.Stat] or 0
		local done = (i < 3 and stats.boughtAwake) or cur >= q.Need
		row.title.Text = q.Title
		row.title.TextColor3 = if done then GREEN else PAPER
		row.count.Text = if done then "완료 ✓" else string.format("%d / %d", math.min(cur, q.Need), q.Need)
		row.count.TextColor3 = if done then GREEN else GOLD
		row.reward.Text = "보상: " .. q.Reward
	end

	local awakeTrialUsed = (player:GetAttribute("AwakeTrialDay") or 0) >= os.time() // 86400
	local bothUnlocked = q1Done and q2Done
	trialAwakeBtn.Visible = not bothUnlocked
	instantAwakeBtn.Visible = not bothUnlocked
	if not bothUnlocked then
		trialAwakeBtn.Text = if trialOn then "🎁 풀각성 1판 체험 켜짐\n(누르면 해제)"
			elseif awakeTrialUsed then "오늘 각성 체험 완료\n(퀘스트로 영구 해금!)"
			else "🎁 오늘 1판 풀각성\n무료 체험하기!"
		trialAwakeBtn.BackgroundColor3 = if trialOn then GREEN elseif awakeTrialUsed then LINE else PINK
		instantAwakeBtn.Text = "💎 보석 " .. AdventureConfig.InstantAwakeGems .. "개로\n이동기+각성 즉시 해금"
	end

	local clearedIds = adv.cleared or {}
	for i, ch in AdventureConfig.Chapters do
		local card = chapterCards[i]
		local cleared = clearedIds[tostring(ch.Id)] == true
		card.stroke.Color = if chapterId == ch.Id then GOLD else LINE
		card.stroke.Thickness = if chapterId == ch.Id then 3 else 1
		card.name.TextColor3 = if chapterId == ch.Id then GOLD else PAPER
		card.reward.Text = if cleared
			then string.format("✓ 정복 완료  ·  클리어 보상 %d 골드", ch.Gold)
			else string.format("클리어 %d 골드  +  첫 정복 보너스 %d 골드!", ch.Gold, ch.FirstBonus)
	end
end

return Panel
