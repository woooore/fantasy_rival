-- 게임에 처음 온 사람: 직업을 고르고 바로 모험으로 떠나는 카드와, 첫 모험에서 조작을 하나씩 알려 주는 안내
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Shop = require(script.Parent.Shop)
local Talk = require(script.Parent.Talk)
local Ui = require(script.Parent.Ui)
local Remote = ReplicatedStorage.Remotes.Lobby
local player = Players.LocalPlayer

local make, round, text, button = Ui.make, Ui.round, Ui.text, Ui.button
local INK, PAPER, GOLD, MUTED, LINE = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED, Ui.LINE
local CARD = Color3.fromRGB(38, 35, 47)
local GREEN = Color3.fromRGB(120, 215, 135)
local PURPLE = Color3.fromRGB(130, 88, 215)

local FirstVisit = {}
FirstVisit.onPick = function(_class: string) end

---------------------------------------------------------------- 첫 화면 카드
local ABOUT = {
	Warrior = "가까이서 베고 막기",
	Archer = "멀리서 활쏘기",
	Rogue = "빠르게 던지고 달리기",
	Mage = "불과 얼음 마법",
	Pirate = "총 쏘고 밧줄 타기",
}
local frame = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(760, 410), BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true }, Ui.screen("FirstVisit", 15))
round(frame, 16)
Ui.panel(frame)
make("UIStroke", { Color = GOLD, Thickness = 2 }, frame)
text(frame, { Position = UDim2.fromOffset(28, 18), Size = UDim2.fromOffset(704, 42), Text = "어서 와요! 어떤 영웅이 될래요?", TextSize = 30, Font = Enum.Font.GothamBlack, TextColor3 = GOLD })
text(frame, { Position = UDim2.fromOffset(28, 60), Size = UDim2.fromOffset(704, 28), Text = "하나 골라 모험을 떠나요. 싸우는 법은 가면서 알려 줄게요", TextSize = 18, Font = Enum.Font.GothamMedium })

local picked = "Warrior"
local cards = {}
for i, id in Config.Order do
	local card = button(frame, { Position = UDim2.fromOffset(28 + (i - 1) * 142, 102), Size = UDim2.fromOffset(136, 196), Text = "", BackgroundColor3 = CARD }, function()
		if not Config.isSoon(id) then
			picked = id
		end
	end)
	local view = Shop.viewport(card, { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(116, 104) })
	text(card, { Position = UDim2.fromOffset(6, 118), Size = UDim2.fromOffset(124, 32), Text = Config.Classes[id].Name, TextSize = 25, Font = Enum.Font.GothamBlack })
	text(card, { Position = UDim2.fromOffset(6, 152), Size = UDim2.fromOffset(124, 38), Text = ABOUT[id], TextSize = 15, TextWrapped = true, TextColor3 = MUTED })
	cards[id] = { stroke = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = LINE, Thickness = 2 }, card), card = card, view = view }
	if Config.Classes[id].OpensAt then
		Ui.soon(card, id)
	end
end

local done = false -- 모험을 떠났거나 둘러보기로 했음
local askedAt = -math.huge
local go = button(frame, { Position = UDim2.fromOffset(28, 316), Size = UDim2.fromOffset(516, 72), TextSize = 27, TextColor3 = Color3.new(1, 1, 1) }, function()
	if os.clock() - askedAt > 3 then
		askedAt = os.clock()
		FirstVisit.onPick(picked)
		Remote:FireServer("Adventure", { class = picked })
	end
end)
button(frame, { Position = UDim2.fromOffset(556, 316), Size = UDim2.fromOffset(176, 72), Text = "먼저 둘러볼게요", TextSize = 17, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	done = true
end)

---------------------------------------------------------------- 첫 모험의 조작 안내 (화면 위쪽)
local touch = Ui.touch
local STEPS = {
	{ id = "Move", title = "움직여 보세요", how = if touch then "화면 왼쪽을 밀면 걷고, 오른쪽을 밀면 둘러봐요" else "W A S D 키로 걷고, 마우스로 둘러봐요" },
	{ id = "Attack", title = "공격해 보세요", how = if touch then "오른쪽 아래의 무기 단추를 눌러요" else "마우스 왼쪽 단추를 눌러요" },
	{ id = "Skill", title = "기술도 써 보세요", how = if touch then "오른쪽 아래의 다른 단추들을 눌러 봐요" else "Q 키나 E 키를 눌러요" },
	{ id = "Talk", title = "! 표시가 있는 사람을 찾아가세요", how = if touch then "바닥의 화살표를 따라가서 말 걸기를 눌러요" else "바닥의 화살표를 따라가서 R 키로 말을 걸어요" },
}
local coach = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(500, 82), BackgroundColor3 = INK, BackgroundTransparency = 0.12, BorderSizePixel = 0, Visible = false }, Ui.screen("Coach", 3))
round(coach, 14)
Ui.scaled(coach)
local coachStroke = make("UIStroke", { Color = GOLD, Thickness = 3 }, coach)
local count = text(coach, { Position = UDim2.fromOffset(14, 16), Size = UDim2.fromOffset(50, 50), BackgroundTransparency = 0, BackgroundColor3 = GOLD, TextColor3 = INK, TextSize = 21, Font = Enum.Font.GothamBlack })
round(count, 25)
local coachTitle = text(coach, { Position = UDim2.fromOffset(78, 10), Size = UDim2.fromOffset(408, 34), TextSize = 23, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left })
local coachHow = text(coach, { Position = UDim2.fromOffset(78, 44), Size = UDim2.fromOffset(408, 28), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left })

local fresh = false -- 이번에 처음 들어온 사람인지
local did: { [string]: boolean } = {}
local walked = 0
local shown, praiseUntil, byeUntil = 1, 0, nil :: number?

-- 기술을 쓸 때마다 Main에서 알려 줍니다
function FirstVisit.used(slot: string)
	if coach.Visible then
		did[if slot == "Primary" then "Attack" elseif slot == "Secondary" then slot else "Skill"] = true
	end
end

function FirstVisit.coach(dt: number, state: Instance?, hum: Humanoid?, paused: boolean)
	local playing = fresh and state ~= nil and state:GetAttribute("Mode") == "Adventure" and state:GetAttribute("Phase") == "Fight"
	if Talk.open and playing then
		for _, step in STEPS do -- 말을 걸 줄 알면 나머지도 다 아는 것으로 봅니다
			did[step.id] = true
		end
	end
	local t = os.clock()
	coach.Visible = playing and not paused and not Talk.open and (byeUntil == nil or t < byeUntil)
	if not coach.Visible then
		return
	end
	if hum and hum.MoveDirection.Magnitude > 0.1 then
		walked += dt
		did.Move = did.Move or walked > 1
	end
	local now = 1
	while STEPS[now] and did[STEPS[now].id] do
		now += 1
	end
	if now ~= shown then
		shown, praiseUntil = now, t + 0.9
	end
	local step = STEPS[now]
	local praise = t < praiseUntil
	if step and praise then
		count.Text = "✓"
		coachTitle.Text, coachHow.Text = Ui.t("잘했어요!"), ""
	elseif step then
		count.Text = now .. "/" .. #STEPS
		coachTitle.Text, coachHow.Text = Ui.t(step.title), Ui.t(step.how)
	else
		byeUntil = byeUntil or t + 7
		count.Text = "✓"
		coachTitle.Text, coachHow.Text = Ui.t("준비 끝! 이제 모험을 즐겨요"), Ui.t("첫 퀘스트를 끝내면 보석 " .. Config.Economy.FirstQuestGems .. "개를 드려요")
	end
	local color = if step and not praise then GOLD else GREEN
	count.BackgroundColor3, coachTitle.TextColor3, coachStroke.Color = color, color, color
	coachStroke.Thickness = 2.5 + math.sin(t * 5)
end

---------------------------------------------------------------- 갱신
-- idle: 대기실에서 아무 창도 열지 않은 상태. 카드가 떠 있으면 true
local readyAt: number? = nil
function FirstVisit.update(idle: boolean): boolean
	local new = player:GetAttribute("Newbie") == true
	fresh = fresh or new
	done = done or player:GetAttribute("MatchId") ~= nil
	-- 친구의 초대로 파티에 들어온 사람은 친구와 놀게 둡니다
	local want = new and not done and idle and player.Character ~= nil and player:GetAttribute("PartyLeader") == nil
	if want and not frame.Visible then
		readyAt = readyAt or os.clock() + 0.8
		if os.clock() >= (readyAt :: number) then
			for id, item in cards do
				Shop.icon(item.view, Items.ById[id .. "_Basic"], 150 / 104)
			end
			frame.Visible = true
		end
	elseif not want then
		frame.Visible = false
	end
	if frame.Visible then
		for id, item in cards do
			local on = id == picked
			item.stroke.Color, item.stroke.Thickness = if on then GOLD else LINE, if on then 4 else 2
			item.card.BackgroundColor3 = if on then Color3.fromRGB(72, 62, 40) else CARD
		end
		go.Text = Ui.t(if os.clock() - askedAt < 3 then "떠나는 중..." else "모험 시작하기!")
		go.BackgroundColor3 = PURPLE:Lerp(Color3.fromRGB(240, 88, 165), math.sin(os.clock() * 4) * 0.5 + 0.5)
	end
	return frame.Visible
end

-- 처음 온 사람에게는 이번 접속 동안 다른 안내 카드를 겹쳐 띄우지 않습니다
function FirstVisit.fresh(): boolean
	return fresh
end

return FirstVisit
