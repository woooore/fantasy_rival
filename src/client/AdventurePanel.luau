-- 솔로 모험 화면: 직업 고르기, 퀘스트 목록, 전직 기술(각각 따로 여는 화면), 쓰러졌을 때 부활
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AdventureConfig = require(ReplicatedStorage.Shared.AdventureConfig)
local Config = require(ReplicatedStorage.Shared.Config)
local GemShop = require(script.Parent.GemShop)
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
Panel.onSoon = function(_class: string) end -- 공개 예정 직업을 눌렀을 때

-- 보석이 모자라면 보석 사기 창을 열고 false
local function afford(price: number): boolean
	local enough = (player:GetAttribute("Gems") or 0) >= price
	if not enough then
		GemShop.open(price)
	end
	return enough
end

local pickedClass = "Warrior"

local frame = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(760, 430),
	BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true,
}, Ui.screen("Adventure", 6))
round(frame, 16)
Ui.panel(frame)
local title = text(frame, { Position = UDim2.fromOffset(28, 18), Size = UDim2.fromOffset(330, 40), TextSize = 29, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = LEFT })
local purse = text(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -154, 0, 20), Size = UDim2.fromOffset(240, 38), TextSize = 18, TextColor3 = GOLD, TextXAlignment = RIGHT })
local topClose = button(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 18), Size = UDim2.fromOffset(112, 42), TextSize = 18, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Panel.onClose()
end)

-- 휴대폰에서도 크게 보이게 세 화면으로 나눕니다: 시작, 퀘스트 목록, 전직 기술
local pages: { [string]: Frame } = {}
for _, id in { "Start", "Quests", "Skills" } do
	pages[id] = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, frame)
end
local page = "Start"
local BOTTOM = 342
local function toPage(parent: string, x: number, width: number, words: string, id: string): TextButton
	return button(pages[parent], { Position = UDim2.fromOffset(x, BOTTOM), Size = UDim2.fromOffset(width, 64), Text = words, TextSize = 19, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
		page = id
	end)
end

---------------------------------------------------------------- 시작: 직업과 이야기
local classButtons = {}
for i, id in Config.PracticeOrder do
	local soon = Config.Classes[id].Soon
	local item = button(pages.Start, { Position = UDim2.fromOffset(28 + (i - 1) * 143, 72), Size = UDim2.fromOffset(132, 62), Text = Config.Classes[id].Name, TextSize = 24, BackgroundColor3 = CARD, TextColor3 = MUTED }, function()
		if soon then
			Panel.onSoon(id)
		else
			Panel.onPick(id)
		end
	end)
	if soon then
		Ui.soon(item)
	else
		classButtons[id] = item
	end
end
local storyCard = make("Frame", { Position = UDim2.fromOffset(28, 148), Size = UDim2.fromOffset(704, 180), BackgroundColor3 = CARD, BorderSizePixel = 0 }, pages.Start)
round(storyCard, 12)
local levelText = text(storyCard, { Position = UDim2.fromOffset(20, 14), Size = UDim2.new(1, -40, 0, 26), TextSize = 19, TextXAlignment = LEFT })
local nowText = text(storyCard, { Position = UDim2.fromOffset(20, 42), Size = UDim2.new(1, -40, 0, 26), TextSize = 18, TextColor3 = GOLD, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd })
local story = text(storyCard, { Position = UDim2.fromOffset(20, 76), Size = UDim2.new(1, -40, 1, -88), TextSize = 17, Font = Enum.Font.GothamMedium, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = TOP })

local leaveButton = button(pages.Start, { Position = UDim2.fromOffset(28, BOTTOM), Size = UDim2.fromOffset(120, 64), Text = "대기실로", TextSize = 19, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Remote:FireServer("Leave")
	Panel.onClose()
end)
local questsButton = toPage("Start", 0, 120, "퀘스트", "Quests")
local skillsButton = toPage("Start", 0, 120, "전직 기술", "Skills")
local startButton = button(pages.Start, { TextSize = 23 }, function()
	Remote:FireServer("Adventure", { class = pickedClass })
	Panel.onClose()
end)

---------------------------------------------------------------- 퀘스트 목록. 아직 안 한 이야기는 가려 둡니다
local rows = {}
local LAST = #AdventureConfig.Classes.Warrior.Quests + 1 -- 맨 끝 칸은 "다음 이야기 준비 중"
local TALL = math.ceil(LAST / 2)
for i = 1, LAST do
	local row = make("Frame", { Position = UDim2.fromOffset(28 + ((i - 1) // TALL) * 358, 72 + ((i - 1) % TALL) * (264 // TALL)), Size = UDim2.fromOffset(346, 264 // TALL - 7), BackgroundColor3 = CARD, BorderSizePixel = 0 }, pages.Quests)
	round(row, 10)
	rows[i] = {
		stroke = make("UIStroke", { Color = GOLD, Thickness = 2, Enabled = false }, row),
		name = text(row, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -136, 1, 0), TextSize = 17, TextXAlignment = LEFT, TextWrapped = true }),
		note = text(row, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 106, 1, 0), TextSize = 15, TextColor3 = MUTED, TextXAlignment = RIGHT, TextWrapped = true }),
	}
end
rows[LAST].name.Text, rows[LAST].note.Text = Ui.t("다음 이야기"), Ui.t("준비 중")
rows[LAST].name.TextColor3 = MUTED
toPage("Quests", 28, 704, "이전", "Start")

---------------------------------------------------------------- 전직 기술
local function skillCard(x: number)
	local card = make("Frame", { Position = UDim2.fromOffset(x, 72), Size = UDim2.fromOffset(346, 226), BackgroundColor3 = CARD, BorderSizePixel = 0 }, pages.Skills)
	round(card, 12)
	return {
		job = text(card, { Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -40, 0, 24), TextSize = 17, TextColor3 = MUTED, TextXAlignment = LEFT }),
		name = text(card, { Position = UDim2.fromOffset(20, 46), Size = UDim2.new(1, -40, 0, 30), TextSize = 22, TextColor3 = GOLD, TextXAlignment = LEFT }),
		desc = text(card, { Position = UDim2.fromOffset(20, 86), Size = UDim2.new(1, -40, 0, 96), TextSize = 17, Font = Enum.Font.GothamMedium, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = TOP }),
		state = text(card, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 20, 1, -12), Size = UDim2.new(1, -40, 0, 24), TextSize = 17, TextXAlignment = LEFT }),
	}
end
local moveCard, awakeCard = skillCard(28), skillCard(386)
text(pages.Skills, { Position = UDim2.fromOffset(28, 306), Size = UDim2.fromOffset(704, 26), Text = "모험의 기술과 레벨은 플레이어와의 대결에는 쓰이지 않아요", TextSize = 15, TextColor3 = MUTED })
toPage("Skills", 28, 120, "이전", "Start")
local trialButton = button(pages.Skills, {
	Position = UDim2.fromOffset(160, BOTTOM), Size = UDim2.fromOffset(280, 64), TextSize = 17, TextWrapped = true, BackgroundColor3 = PINK, TextColor3 = Color3.new(1, 1, 1),
}, function()
	Remote:FireServer("AwakeTrial")
end)
local instantButton = button(pages.Skills, {
	Position = UDim2.fromOffset(452, BOTTOM), Size = UDim2.fromOffset(280, 64), TextSize = 17, TextWrapped = true, BackgroundColor3 = GEM, TextColor3 = INK,
	Text = "보석 " .. AdventureConfig.InstantAwakeGems .. "개로\n두 기술 바로 배우기",
}, function()
	if afford(AdventureConfig.InstantAwakeGems) then
		Remote:FireServer("BuyAwake", pickedClass)
	end
end)

---------------------------------------------------------------- 쓰러졌을 때
local downFrame = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(460, 306),
	BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true,
}, Ui.screen("AdventureDown", 10))
round(downFrame, 16)
Ui.panel(downFrame)
make("UIStroke", { Color = GOLD, Thickness = 2 }, downFrame)
text(downFrame, { Position = UDim2.fromOffset(24, 18), Size = UDim2.new(1, -48, 0, 36), Text = "쓰러졌어요!", TextSize = 25, Font = Enum.Font.GothamBlack, TextColor3 = GOLD })
text(downFrame, { Position = UDim2.fromOffset(24, 56), Size = UDim2.new(1, -48, 0, 40), Text = "퀘스트 진행은 그대로 남아 있어요. 마을에서 깨어나면 싸우던 보스는 체력을 회복해요.", TextSize = 14, Font = Enum.Font.Gotham, TextColor3 = MUTED, TextWrapped = true })
local function reviveButton(x: number, y: number, width: number, words: string, how: string, color: Color3)
	button(downFrame, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, 54), TextSize = 17, BackgroundColor3 = color, TextColor3 = INK, Text = words }, function()
		if how ~= "Gems" or afford(AdventureConfig.ReviveGems) then
			Remote:FireServer("AdventureRevive", how)
		end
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
		page = "Start" -- 다음에 열면 처음 화면부터
		return
	end
	for id, item in pages do
		item.Visible = id == page
	end
	title.Text = Ui.t(if page == "Quests" then "퀘스트" elseif page == "Skills" then "전직 기술" else "솔로 모험")
	pickedClass = currentPick
	local stats = readStats()
	local cfg = AdventureConfig.Classes[pickedClass]
	local level = AdventureConfig.levelOf(stats.exp)
	local job = AdventureConfig.jobOf(pickedClass, stats.step)

	topClose.Text = Ui.t(if inMatch then "계속하기" else "닫기")
	leaveButton.Visible = inMatch
	local x = if inMatch then 160 else 28
	questsButton.Position, skillsButton.Position = UDim2.fromOffset(x, BOTTOM), UDim2.fromOffset(x + 132, BOTTOM)
	startButton.Position = UDim2.fromOffset(x + 264, BOTTOM)
	startButton.Size = UDim2.fromOffset(732 - x - 264, 64)
	startButton.Text = Ui.t(if not inMatch then "마을로 가기" elseif playing ~= pickedClass then "이 직업으로 바꾸기" else "마을 광장으로 돌아가기")
	purse.Text = Ui.t("골드 " .. (player:GetAttribute("Gold") or 0) .. "   보석 " .. (player:GetAttribute("Gems") or 0))
	levelText.Text = Ui.t(string.format("%s Lv.%d  (체력 +%d%%  공격력 +%d%%)", cfg.Jobs[job] or Config.Classes[pickedClass].Name, level, (level - 1) * 8, (level - 1) * 6))
	for id, item in classButtons do
		item.BackgroundColor3 = if id == pickedClass then GOLD else CARD
		item.TextColor3 = if id == pickedClass then INK else PAPER
	end
	story.Text = Ui.t(cfg.Story)

	local trialOn = player:GetAttribute("AwakeTrialOn") == true
	local hasMove = stats.boughtAwake or stats.move or job >= 1
	local hasAwake = stats.boughtAwake or stats.awake or job >= 2
	for i, card in { moveCard, awakeCard } do
		local skill = if i == 1 then cfg.Move else cfg.Awake
		local has = if i == 1 then hasMove else hasAwake
		card.job.Text = Ui.t(i .. "차 전직: " .. cfg.Jobs[i])
		card.name.Text = Ui.t(skill.Name .. (if i == 1 then "  (F)" else ""))
		card.desc.Text = Ui.t(skill.Desc)
		card.state.Text = Ui.t(if has then "배웠어요 ✓" elseif trialOn then "체험 중" else "아직 못 배움")
		card.state.TextColor3 = if has then GREEN elseif trialOn then PINK else MUTED
	end

	local current = cfg.Quests[stats.step]
	rows[LAST].stroke.Enabled = current == nil
	nowText.Text = Ui.t(if not current then "1장을 끝냈어요! 다음 이야기는 준비 중이에요" else "다음 퀘스트: " .. current.Title)
	for i, quest in cfg.Quests do
		local row = rows[i]
		local done, now = i < stats.step, i == stats.step
		row.stroke.Enabled = now
		row.name.Text = Ui.t(i .. ". " .. (if done or now then quest.Title else "???"))
		row.name.TextColor3 = if done then GREEN elseif now then GOLD else MUTED
		row.note.Text = Ui.t(if done then "✓"
			elseif quest.Job then cfg.Jobs[quest.Job] .. " 전직"
			elseif quest.Final then "1장의 끝"
			elseif now then (if stats.active then "진행 중" else "시작 전")
			else "")
	end

	local both = hasMove and hasAwake
	trialButton.Visible, instantButton.Visible = not both, not both
	local used = (player:GetAttribute("AwakeTrialDay") or 0) >= os.time() // 86400
	trialButton.Text = Ui.t(if trialOn then "체험 켜짐\n(누르면 해제)" elseif used then "오늘 체험은\n이미 썼어요" else "오늘 한 번 무료로\n두 기술 써 보기")
	trialButton.BackgroundColor3 = if trialOn then GREEN elseif used then LINE else PINK
end

return Panel
