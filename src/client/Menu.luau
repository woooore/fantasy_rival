-- 대기실 메뉴: 모드 선택(과녁 연습·봇전·대결·모험), 직업 선택, 상점, 하루 1판 무료 스킨 체험 배너, 공용 대기열 합류
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local AdventureConfig = require(ReplicatedStorage.Shared.AdventureConfig)
local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Adventure = require(script.Parent.AdventurePanel)
local Deals = require(script.Parent.Deals)
local Draw = require(script.Parent.Draw)
local FirstVisit = require(script.Parent.FirstVisit)
local Loading = require(script.Parent.Loading)
local Practice = require(script.Parent.PracticePanel)
local Pvp = require(script.Parent.PvpPanel)
local Shop = require(script.Parent.Shop)
local SkillInfo = require(script.Parent.SkillInfo)
local Talk = require(script.Parent.Talk)
local Ui = require(script.Parent.Ui)
local VotePanel = require(script.Parent.VotePanel)
local Welcome = require(script.Parent.Welcome)
local Wheel = require(script.Parent.Wheel)
local GemShop = require(script.Parent.GemShop)
local Remote = ReplicatedStorage.Remotes.Lobby
local player = Players.LocalPlayer

local make, round, text, button = Ui.make, Ui.round, Ui.text, Ui.button
local INK, PAPER, GOLD, MUTED, LINE = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED, Ui.LINE
local PINK = Color3.fromRGB(240, 88, 165)
local GREEN = Color3.fromRGB(115, 190, 125)
local LEFT = Enum.TextXAlignment.Left
local CARD = Color3.fromRGB(38, 35, 47)

local Menu = {}
Menu.paused = false
local open: string? = nil -- "Target" | "Bot" | "PVP" | "Adventure" | "Class" | "Closet" | "Shop" | "Deals" | "Draw" | "Wheel"
local picked = "Warrior"
-- 경기 중에 연 옷장. 대결은 라운드 사이와 다시 나오기를 기다릴 때, 모험과 연습은 언제든 열 수 있습니다
local dressing, canDress = false, false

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
	toast.Text = Ui.t(message)
	toast.TextTransparency, toast.BackgroundTransparency = 0, 0.1
	task.delay(2.4, function()
		if id == toastId then
			TweenService:Create(toast, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		end
	end)
end

---------------------------------------------------------------- 대기실 기본 화면
local home = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
local function show(screen: string?)
	open = screen
end
-- 왼쪽은 놀 거리, 오른쪽은 꾸미기. 옷장은 대기실에 있는 진짜 옷장으로도 열 수 있습니다
local function column(anchor: Vector2, position: UDim2, width: number, height: number): Frame
	local item = make("Frame", { AnchorPoint = anchor, Position = position, Size = UDim2.fromOffset(width, height), BackgroundTransparency = 1 }, home)
	Ui.scaled(item)
	return item
end
local function menuButton(parent: Frame, y: number, width: number, screen: string, words: string, color: Color3?): TextButton
	return button(parent, {
		Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(width, 56), Text = words, TextSize = 20,
		BackgroundColor3 = color or INK, TextColor3 = if color == GOLD then INK else PAPER, BackgroundTransparency = if color then 0 else 0.15,
	}, function()
		show(screen)
	end)
end
local side = column(Vector2.new(0, 0.5), UDim2.new(0, 20, 0.5, 0), 200, 254)
menuButton(side, 0, 200, "PVP", "플레이어와의 대결", GOLD)
local adventureButton = menuButton(side, 66, 200, "Adventure", "솔로 모험", Color3.fromRGB(130, 88, 215))
menuButton(side, 132, 200, "Bot", "봇전")
menuButton(side, 198, 200, "Target", "과녁 연습")
-- 처음 왔거나 서버에 혼자 있으면 기다리지 않고 놀 수 있는 모험을 권합니다
local recommend = Ui.badge(adventureButton, "추천!")
recommend.Position = UDim2.new(1, -40, 0, -9) -- 위쪽 단추의 글씨를 가리지 않게 오른쪽 끝에
local recommendStroke = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = GOLD, Thickness = 3 }, adventureButton)
local style = column(Vector2.new(1, 0), UDim2.new(1, -20, 0, 64), 220, 326)
local purse = text(style, {
	Size = UDim2.fromOffset(168, 44), BackgroundTransparency = 0.15, BackgroundColor3 = INK, TextColor3 = GOLD, TextScaled = true, Font = Enum.Font.GothamBlack,
})
round(purse, 10)
make("UITextSizeConstraint", { MaxTextSize = 18 }, purse)
make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, purse)
button(style, { Position = UDim2.fromOffset(174, 0), Size = UDim2.fromOffset(46, 44), Text = "+", TextSize = 30, BackgroundColor3 = PINK, TextColor3 = Color3.new(1, 1, 1) }, function()
	GemShop.open() -- 보석 사기
end)
Deals.card(style, UDim2.fromOffset(0, 56), UDim2.fromOffset(220, 106), function()
	show("Deals")
end)
-- 휴대폰의 점프 단추와 겹치지 않게 세 줄을 낮게 쌓습니다
local function small(x: number, y: number, width: number, screen: string, words: string): TextButton
	local item = menuButton(style, y, width, screen, words)
	item.Position, item.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, 46)
	return item
end
small(0, 172, 105, "Closet", "옷장")
small(115, 172, 105, "Shop", "상점")
small(0, 226, 105, "Class", "직업")
small(115, 226, 105, "Draw", "뽑기")
local wheelButton = small(0, 280, 220, "Wheel", "돌림판")
Ui.size(wheelButton, 18)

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
local classPanel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(780, 474), BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true }, gui)
round(classPanel, 16)
Ui.panel(classPanel)
local classTitle = text(classPanel, { Position = UDim2.fromOffset(28, 16), Size = UDim2.fromOffset(724, 40), TextSize = 27, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd })
local classButtons = {}
local soonNotice -- 아래에서 정합니다
local function pick(id: string)
	if Config.isSoon(id) then
		soonNotice(id)
		return
	end
	picked = id
	Remote:FireServer("Pick", id)
end
-- 공개 예정인 직업은 보이기만 하고, 누르면 어디서 써 볼 수 있는지 알려 줍니다
function soonNotice(id: string)
	Menu.toast(Config.Classes[id].Name .. "은 봇전과 과녁 연습에서 먼저 써 볼 수 있어요")
end
for i, id in Config.Order do
	local item = button(classPanel, { Position = UDim2.fromOffset(28 + (i - 1) * 147, 68), Size = UDim2.fromOffset(136, 62), Text = Config.Classes[id].Name, TextSize = 24, BackgroundColor3 = CARD, TextColor3 = MUTED }, function()
		if Config.isSoon(id) then
			soonNotice(id)
		else
			pick(id)
		end
	end)
	if Config.Classes[id].OpensAt then
		Ui.soon(item, id, function()
			classButtons[id] = item
		end)
	else
		classButtons[id] = item
	end
end
local classNote = text(classPanel, { Position = UDim2.fromOffset(28, 140), Size = UDim2.fromOffset(724, 26), TextSize = 17, Font = Enum.Font.GothamMedium, TextColor3 = MUTED, TextXAlignment = LEFT })
local describe = SkillInfo.new(classPanel, 28, 176, 350, 2, 374, 88, 18)
-- 모험에서 배운 기술. 대결에서도 쓸 수 있다는 것을 직업을 고를 때 알려 줍니다
local skillNote = text(classPanel, { Position = UDim2.fromOffset(28, 356), Size = UDim2.fromOffset(724, 28), TextSize = 17, TextXAlignment = LEFT })
local function paintSkills()
	local ok, saved = pcall(function()
		return HttpService:JSONDecode(player:GetAttribute("Adventure") or "{}")
	end)
	local stats = ok and type(saved) == "table" and saved.classes and saved.classes[picked]
	local move, awake = false, false
	if stats then
		move, awake = AdventureConfig.skills(picked, stats)
	end
	local info = AdventureConfig.Classes[picked]
	skillNote.Visible = info ~= nil -- 해적은 아직 모험 이야기가 없습니다
	skillNote.TextColor3 = if move or awake then GOLD else MUTED
	skillNote.Text = Ui.t(if move and awake then "모험 기술: " .. info.Move.Name .. " (F), " .. info.Awake.Name
		elseif move then "모험 기술: " .. info.Move.Name .. " (F)"
		elseif awake then "모험 기술: " .. info.Awake.Name
		else "🔒 모험에서 전직하면 대결에서도 쓰는 새 기술을 배워요")
end
local function paint()
	for id, item in classButtons do
		item.BackgroundColor3 = if id == picked then GOLD else CARD
		item.TextColor3 = if id == picked then INK else PAPER
	end
	classNote.Text = Ui.t("체력 " .. Config.Classes[picked].Health .. "  ·  " .. Config.Classes[picked].Desc)
	describe(picked)
	paintSkills()
end

-- 전사는 오늘의 참치 체험이 남아 있으면 참치를 먼저 권합니다
local function recommended(): string
	local daily = Items.ById[Items.DailyTrial]
	return if picked == daily.Class and player:GetAttribute("TrialItem") == daily.Id then daily.Id else Items.TrialDefaults[picked]
end

-- 직업 선택 중 바로 누를 수 있는 하루 1판 유료 스킨 무료 체험 버튼
local trialBanner = button(classPanel, {
	Position = UDim2.fromOffset(28, 394), Size = UDim2.fromOffset(500, 60),
	TextSize = 16, TextWrapped = true, BackgroundColor3 = PINK, TextColor3 = Color3.new(1, 1, 1),
}, function()
	local rec = recommended()
	if rec then
		Remote:FireServer("Trial", rec)
	end
end)

local startButton = button(classPanel, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 394), Size = UDim2.fromOffset(212, 60), Text = "확인", TextSize = 24 }, function()
	Remote:FireServer("Pick", picked)
	show(nil)
end)

local function closeCloset()
	dressing = false
	Menu.paused = false
end
function Menu.dress()
	if dressing then
		closeCloset()
	elseif canDress then
		dressing = true
	end
end
-- 경기 중에는 직업을 고르던 자리에 옷장 단추가 나옵니다
local dressButton = button(classPanel, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 394), Size = UDim2.fromOffset(212, 60), Text = "옷 갈아입기", TextSize = 22, BackgroundColor3 = Color3.fromRGB(130, 88, 215), TextColor3 = Color3.new(1, 1, 1) }, Menu.dress)

Shop.close = function()
	if dressing then
		closeCloset()
	end
	show(nil)
end
Shop.onPickClass = pick
Draw.close = Shop.close
Deals.close = Shop.close
FirstVisit.onPick = pick
Wheel.close = Shop.close
Welcome.onFight = function()
	pick("Warrior")
	show("Bot")
end
Shop.gems = GemShop.open
Pvp.onClose = Shop.close
Pvp.toast = Menu.toast
Practice.onPick = pick
Practice.onClose = function()
	Menu.paused = false
	show(nil)
end
Adventure.onPick = pick
Adventure.onSoon = soonNotice
Adventure.onClose = function()
	Menu.paused = false
	show(nil)
end

---------------------------------------------------------------- 대전 중 메뉴
local pause = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(360, 230), BackgroundColor3 = INK, BackgroundTransparency = 0.05, BorderSizePixel = 0, Visible = false }, gui)
round(pause, 14)
Ui.panel(pause)
local pauseText = text(pause, { Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -40, 0, 56), TextSize = 17, TextWrapped = true })
button(pause, { Position = UDim2.fromOffset(30, 84), Size = UDim2.new(1, -60, 0, 54), Text = "계속하기" }, function()
	Menu.paused = false
end)
button(pause, { Position = UDim2.fromOffset(30, 150), Size = UDim2.new(1, -60, 0, 54), Text = "대기실로 나가기", BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Menu.paused = false
	Remote:FireServer("Leave")
end)
local corner = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 64), Size = UDim2.fromOffset(248, 40), BackgroundTransparency = 1 }, gui)
Ui.scaled(corner)
local closetButton = button(corner, { Size = UDim2.fromOffset(120, 40), Text = if Ui.touch then "옷장" else "옷장 (B)", TextSize = 16, BackgroundColor3 = INK, BackgroundTransparency = 0.2, TextColor3 = PAPER }, Menu.dress)
local pauseButton = button(corner, { Position = UDim2.fromOffset(128, 0), Size = UDim2.fromOffset(120, 40), Text = if Ui.touch then "메뉴" else "메뉴 (M)", TextSize = 16, BackgroundColor3 = INK, BackgroundTransparency = 0.2, TextColor3 = PAPER }, function()
	Menu.toggle()
end)

-- 대기실에서 창을 열어 둔 상태인지
function Menu.busy(): boolean
	return open ~= nil
end

function Menu.toggle()
	if dressing then
		closeCloset()
	elseif player:GetAttribute("MatchId") then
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
	elseif action == "Spun" then
		Wheel.spun(value)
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
	purse.Text = Ui.t((player:GetAttribute("Gold") or 0) .. " 골드  ·  " .. (player:GetAttribute("Gems") or 0) .. " 보석")
	local queued = player:GetAttribute("Queued")
	queueBar.Visible = queued ~= nil
	if queued then
		local size = player:GetAttribute("QueueSize") or 1
		queueText.Text = Ui.t((if size == "FFA" then "개인전 참가자를 모으는 중  " else "대전 상대를 찾는 중 (" .. size .. " 대 " .. size .. ")  ") .. math.max(0, math.floor(Workspace:GetServerTimeNow() - queued)) .. "초")
		fillButton.Visible = size ~= 1 and Pvp.isLeader()
	end
	local openNotice = ReplicatedStorage:GetAttribute("QueueNotice")
	publicBar.Visible = not inMatch and queued == nil and open == nil and type(openNotice) == "string" and openNotice ~= ""
	if publicBar.Visible then
		publicText.Text = Ui.t("🔥 " .. (openNotice :: string))
	end

	local welcoming = FirstVisit.update(not inMatch and open == nil and queued == nil)
	side.Visible, style.Visible = open == nil and not welcoming, open == nil and not welcoming
	recommend.Visible = player:GetAttribute("Newbie") == true or #Players:GetPlayers() == 1
	recommendStroke.Enabled = recommend.Visible
	recommendStroke.Thickness = 2.5 + math.sin(os.clock() * 5) * 1.5
	local today = os.time() // 86400
	local freeSpin = (player:GetAttribute("SpinDay") or today) < today
	wheelButton.Text = Ui.t(if freeSpin then "돌림판\n무료!" else "돌림판")
	local glow = math.sin(os.clock() * 5) * 0.5 + 0.5 -- 무료로 돌릴 수 있으면 반짝입니다
	wheelButton.TextColor3 = if freeSpin then INK else PAPER
	wheelButton.BackgroundColor3, wheelButton.BackgroundTransparency = if freeSpin then PINK:Lerp(GOLD, glow) else INK, if freeSpin then 0 else 0.15
	Welcome.update(not inMatch and open == nil and queued == nil and not FirstVisit.fresh())
	-- 개인전에서 쓰러지면 다시 나올 때까지 직업을 바꿀 수 있습니다
	local respawnAt = if phase == "Fight" then player:GetAttribute("RespawnAt") else nil
	classPanel.Visible = picking or respawnAt ~= nil or open == "Class"
	classTitle.Text = Ui.t(if picking and state then (state:GetAttribute("Message") or "") .. "  " .. math.max(0, math.ceil((state:GetAttribute("EndsAt") or 0) - Workspace:GetServerTimeNow())) .. "초"
		elseif respawnAt then math.max(0, math.ceil(respawnAt - Workspace:GetServerTimeNow())) .. "초 뒤에 다시 나와요. 직업을 바꿀 수 있어요"
		else "직업 고르기")
	startButton.Visible = open == "Class"
	dressButton.Visible = not startButton.Visible

	-- 경기 중 옷장
	local mode = state and state:GetAttribute("Mode")
	local free = (mode == "Adventure" or mode == "Practice") and phase == "Fight" and not Talk.open
	canDress = inMatch and (free or picking or respawnAt ~= nil)
	if dressing and not canDress then
		closeCloset()
	elseif dressing and free then
		Menu.paused = true -- 옷을 고르는 동안 마우스를 풉니다
	end
	closetButton.Visible = inMatch and free
	if dressing then
		classPanel.Visible = false
	end
	if classPanel.Visible then
		paint()
		local recId = recommended()
		local recItem = recId and Items.ById[recId]
		local trialUsed = recId ~= Items.DailyTrial and (player:GetAttribute("TrialDay") or 0) >= today
		local activeTrial = player:GetAttribute("TrialItem")
		trialBanner.Visible = recItem ~= nil and not trialUsed
		if recItem then
			local on = activeTrial == recItem.Id
			trialBanner.Text = Ui.t(if on
				then "🎁 [" .. recItem.Name .. "] 1판 무료 체험 장착 중! (누르면 해제)"
				else "🎁 오늘 1판 무료 체험 가능: [" .. recItem.Name .. "] 착용하고 싸우기!")
			trialBanner.BackgroundColor3 = if on then GREEN else PINK
		end
	end

	if dressing then
		local class = if free and player.Character then player.Character:GetAttribute("Class") else nil
		Shop.open(class or picked, true)
		local endsAt = if free then nil elseif respawnAt then respawnAt elseif state then state:GetAttribute("EndsAt") else nil
		Shop.countdown(if endsAt then math.max(0, math.ceil(endsAt - Workspace:GetServerTimeNow())) else nil)
	elseif open == "Shop" or open == "Closet" then
		Shop.open(picked, open == "Closet")
	else
		Shop.hide()
	end
	Shop.update()
	Draw.update(open == "Draw")
	Deals.update(open == "Deals", inMatch)
	Wheel.update(open == "Wheel", inMatch)
	GemShop.update(inMatch)
	Pvp.update(open == "PVP", inMatch)

	local practice = mode == "Practice"
	local adventure = mode == "Adventure"
	local down = phase == "Down"
	local foe = if practice and state then state:GetAttribute("Foe") else open
	Practice.update(open == "Bot" or open == "Target" or (practice and (Menu.paused and not dressing or down)), inMatch, practice and down, picked, foe)
	Adventure.update(open == "Adventure" or (adventure and Menu.paused and not dressing), inMatch, adventure and down, picked, if adventure and state then state:GetAttribute("Class") else nil)
	Talk.update(adventure and phase == "Fight", Menu.paused)

	pause.Visible = Menu.paused and not practice and not adventure
	pauseButton.Visible = inMatch and not Menu.paused and not down and phase ~= "Vote" and phase ~= "Loading"
	if pause.Visible then
		pauseText.Text = Ui.t(if mode == "FFA" then "지금 나가면 순위 보상을 받지 못해요" elseif state and (state:GetAttribute("Size") or 1) > 1 then "지금 나가면 우리 팀이 불리해져요" else "지금 나가면 상대가 승리해요")
	end
end

return Menu
