-- PVP 시작 전 실시간 맵 투표 화면: 플레이어들이 투표한 맵들 중에서 무작위 추첨으로 결정됩니다
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)
local Remote = ReplicatedStorage.Remotes.Lobby
local player = Players.LocalPlayer

local make, round, text, button = Ui.make, Ui.round, Ui.text, Ui.button
local INK, PAPER, GOLD, MUTED, LINE = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED, Ui.LINE

local VotePanel = {}

local gui = Ui.screen("VotePanel", 9)
local frame = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(920, 390),
	BackgroundColor3 = INK, BackgroundTransparency = 0.04, BorderSizePixel = 0, Visible = false, Active = true,
}, gui)
round(frame, 16)
Ui.scaled(frame)
make("UIStroke", { Color = GOLD, Thickness = 2 }, frame)

local header = text(frame, { Position = UDim2.fromOffset(28, 22), Size = UDim2.new(1, -56, 0, 36), TextSize = 30, Font = Enum.Font.GothamBlack, TextColor3 = GOLD })
text(frame, {
	Position = UDim2.fromOffset(28, 62), Size = UDim2.new(1, -56, 0, 26), TextSize = 16, Font = Enum.Font.GothamMedium, TextColor3 = MUTED,
	Text = "맵을 눌러 투표하세요. 시간이 끝나면 투표된 맵 중에서 하나를 뽑아요. 표가 많을수록 잘 뽑혀요.",
})

local cards = {}
local count = #Config.MapOrder
local gap = 14
local width = math.floor((864 - gap * (count - 1)) / count)
for i, id in Config.MapOrder do
	local info = Config.Maps[id]
	local card = button(frame, {
		Position = UDim2.fromOffset(28 + (i - 1) * (width + gap), 112), Size = UDim2.fromOffset(width, 210),
		BackgroundColor3 = info.Color:Lerp(INK, 0.25), Text = "", AutoButtonColor = true,
	}, function()
		Remote:FireServer("VoteMap", id)
	end)
	round(card, 12)
	local stroke = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = LINE, Thickness = 2 }, card)
	local swatch = make("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 96), BackgroundColor3 = info.Color, BorderSizePixel = 0 }, card)
	round(swatch, 8)
	text(swatch, { Size = UDim2.fromScale(1, 1), Text = info.Name, TextSize = 20, Font = Enum.Font.GothamBlack, TextWrapped = true, TextStrokeTransparency = 0.4 })
	local votesText = text(card, { Position = UDim2.fromOffset(10, 118), Size = UDim2.new(1, -20, 0, 36), Text = "0표", TextSize = 24, Font = Enum.Font.GothamBlack, TextColor3 = PAPER })
	local statusText = text(card, { Position = UDim2.fromOffset(10, 162), Size = UDim2.new(1, -20, 0, 32), Text = "투표하기", TextSize = 15, TextColor3 = MUTED })
	cards[id] = { stroke = stroke, votes = votesText, status = statusText }
end

local footer = text(frame, { Position = UDim2.fromOffset(28, 338), Size = UDim2.new(1, -56, 0, 30), TextSize = 16, TextColor3 = PAPER })

function VotePanel.update(state: Instance?)
	local voting = state ~= nil and state:GetAttribute("Phase") == "Vote"
	frame.Visible = voting
	if not voting or not state then
		return
	end
	local remain = math.max(0, math.ceil((state:GetAttribute("EndsAt") or 0) - Workspace:GetServerTimeNow()))
	header.Text = string.format("어느 맵에서 싸울까요?  %d초", remain)
	local ok, counts = pcall(function()
		return HttpService:JSONDecode(state:GetAttribute("Votes") or "{}")
	end)
	local tally = if ok and type(counts) == "table" then counts else {}
	local myPick = player:GetAttribute("VotedMap")
	local total = 0
	for _, n in tally do
		total += tonumber(n) or 0
	end
	for id, card in cards do
		local v = tonumber(tally[id]) or 0
		local mine = myPick == id
		card.stroke.Color = if mine then GOLD else LINE
		card.stroke.Thickness = if mine then 4 else 1.5
		card.votes.Text = v .. "표"
		card.votes.TextColor3 = if v > 0 then GOLD else MUTED
		local pct = if total > 0 and v > 0 then string.format("추첨 확률 %d%%", math.round(v / total * 100)) else ""
		card.status.Text = if mine then "✓ 내 투표 (" .. pct .. ")" elseif pct ~= "" then pct else "클릭해 투표"
		card.status.TextColor3 = if mine then GOLD else PAPER
	end
	footer.Text = if total > 0
		then string.format("현재 총 %d표 투표 완료 — 투표된 표 중에서 제비뽑기로 결정됩니다!", total)
		else "아직 투표가 없으면 모든 전장 중에서 무작위로 선택됩니다"
end

return VotePanel
