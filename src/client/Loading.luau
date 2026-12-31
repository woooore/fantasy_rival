-- 연습장, PVP, 솔로 모험에 들어갈 때 전투 TIP과 함께 보여 주는 전체화면 로딩 화면
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AdventureConfig = require(ReplicatedStorage.Shared.AdventureConfig)
local Config = require(ReplicatedStorage.Shared.Config)
local Tips = require(ReplicatedStorage.Shared.Tips)
local Ui = require(script.Parent.Ui)
local player = Players.LocalPlayer

local make, round, text = Ui.make, Ui.round, Ui.text
local INK, PAPER, GOLD, MUTED, LINE = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED, Ui.LINE

local Loading = {}

local gui = Ui.screen("LoadingScreen", 18)
local root = make("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(14, 13, 20), BorderSizePixel = 0, Visible = false, Active = true,
}, gui)

local center = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromOffset(760, 260), BackgroundTransparency = 1,
}, root)
Ui.scaled(center)

local badge = text(center, {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(240, 34),
	BackgroundColor3 = GOLD, BackgroundTransparency = 0, TextColor3 = INK, TextSize = 16, Font = Enum.Font.GothamBlack,
})
round(badge, 17)

local title = text(center, {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 52), Size = UDim2.fromOffset(740, 56),
	TextSize = 42, Font = Enum.Font.GothamBlack, TextColor3 = PAPER,
})
local sub = text(center, {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 114), Size = UDim2.fromOffset(700, 30),
	TextSize = 18, Font = Enum.Font.GothamMedium, TextColor3 = MUTED,
})

local barBack = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 172), Size = UDim2.fromOffset(520, 12),
	BackgroundColor3 = LINE, BorderSizePixel = 0,
}, center)
round(barBack, 6)
local barFill = make("Frame", { Size = UDim2.fromScale(0.2, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, barBack)
round(barFill, 6)

local tipBox = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -48), Size = UDim2.fromOffset(820, 108),
	BackgroundColor3 = Color3.fromRGB(26, 24, 36), BorderSizePixel = 0,
}, root)
round(tipBox, 14)
Ui.scaled(tipBox)
make("UIStroke", { Color = GOLD, Thickness = 1.5, Transparency = 0.35 }, tipBox)
text(tipBox, {
	Position = UDim2.fromOffset(24, 14), Size = UDim2.fromOffset(200, 24), Text = "💡 오늘의 전투 TIP",
	TextSize = 16, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left,
})
local tipLabel = text(tipBox, {
	Position = UDim2.fromOffset(24, 42), Size = UDim2.new(1, -48, 0, 52),
	TextSize = 17, Font = Enum.Font.GothamMedium, TextColor3 = PAPER, TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
})

local lastMatchId: string? = nil
local lastMap: string? = nil
local lastPhase: string? = nil
local shown = false
local showUntil = 0
local startedAt = 0

local MODE_NAMES = {
	PVP = "플레이어와의 대결",
	FFA = "개인전",
	Practice = "혼자 연습",
	Adventure = "솔로 모험",
}

local function trigger(mode: string?, duration: number)
	shown = true
	startedAt = os.clock()
	showUntil = startedAt + duration
	tipLabel.Text = Tips.pick(mode)
end

function Loading.update(state: Instance?)
	local matchId = player:GetAttribute("MatchId")
	local phase = if state then state:GetAttribute("Phase") else nil
	local mode = if state then state:GetAttribute("Mode") else nil
	local map = if state then state:GetAttribute("Map") else nil

	if matchId ~= lastMatchId then
		lastMatchId = matchId
		lastMap = map
		if matchId and phase ~= "Vote" then
			trigger(mode, 1.45)
		end
	elseif matchId and map and map ~= lastMap and phase ~= "Vote" then
		lastMap = map
		trigger(mode, 1.35)
	end

	-- 연습에서 같은 맵으로 다시 시작할 때는 화면을 가리지 않습니다
	if phase == "Loading" and lastPhase ~= "Loading" and not shown and mode ~= "Practice" then
		trigger(mode, 1.4)
	end
	lastPhase = phase

	-- 불러오기가 끝나면 바로 사라져 투표나 전투를 가리지 않습니다
	if matchId == nil or (phase ~= nil and phase ~= "Loading") then
		shown = false
	end
	local active = shown
	root.Visible = active
	if not active then
		return
	end

	badge.Text = MODE_NAMES[mode or "PVP"] or "전장 이동 중"
	local chapterId = state and state:GetAttribute("Chapter")
	local chapter = chapterId and AdventureConfig.Chapters[chapterId]
	local mapInfo = map and Config.Maps[map]
	title.Text = if chapter then chapter.Name elseif mapInfo then mapInfo.Name else "전장을 준비하는 중..."
	local msg = state and state:GetAttribute("Message")
	sub.Text = if type(msg) == "string" and msg ~= "" then msg
		elseif chapter then chapter.Desc
		elseif mode == "Practice" then "언제든 M 키로 직업과 상대를 바꿀 수 있습니다"
		else "곧 전투가 시작됩니다. 장비와 기술을 확인하세요!"

	local progress = math.clamp((os.clock() - startedAt) / math.max(0.4, showUntil - startedAt), 0.12, 1)
	barFill.Size = UDim2.fromScale(progress, 1)
end

return Loading
