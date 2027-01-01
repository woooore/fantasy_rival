-- 보석 사기 창. 어느 화면에서든 위에 떠서 열리고, 닫으면 보던 화면으로 돌아갑니다
-- 물건을 사다가 보석이 모자라면 몇 개가 더 필요한지와 알맞은 묶음을 함께 알려 줍니다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Items = require(ReplicatedStorage.Shared.Items)
local Shop = require(script.Parent.Shop)
local Ui = require(script.Parent.Ui)
local Remote = ReplicatedStorage.Remotes.Lobby
local player = Players.LocalPlayer

local make, round, text, button = Ui.make, Ui.round, Ui.text, Ui.button
local INK, PAPER, GOLD, MUTED, LINE = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED, Ui.LINE
local PINK, CARD = Color3.fromRGB(240, 88, 165), Color3.fromRGB(38, 35, 47)
local LEFT = Enum.TextXAlignment.Left
local WHITE = Color3.new(1, 1, 1)

local GemShop = {}
local target = 0 -- 사려던 물건의 보석 가격 (그냥 열었으면 0)

local gui = Ui.screen("GemShop", 17)
local frame = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(720, 424), BackgroundColor3 = INK, BackgroundTransparency = 0.02, BorderSizePixel = 0, Visible = false, Active = true }, gui)
round(frame, 16)
Ui.panel(frame)
make("UIStroke", { Color = PINK, Thickness = 2 }, frame)
text(frame, { Position = UDim2.fromOffset(28, 18), Size = UDim2.fromOffset(300, 40), Text = "보석 사기", TextSize = 29, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = LEFT })
local have = text(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -152, 0, 18), Size = UDim2.fromOffset(230, 42), TextSize = 19, TextXAlignment = Enum.TextXAlignment.Right })
button(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 18), Size = UDim2.fromOffset(112, 42), Text = "닫기", TextSize = 18, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	GemShop.hide()
end)
local message = text(frame, { Position = UDim2.fromOffset(28, 66), Size = UDim2.fromOffset(664, 30), TextSize = 18, TextXAlignment = LEFT })

-- 가장 작은 묶음보다 로벅스당 몇 % 더 주는지
local first = Items.Packs[1]
local function bonus(pack): number
	return math.floor((pack.Gems / pack.Robux) / (first.Gems / first.Robux) * 100 - 100)
end

local cards = {}
for i, pack in Items.Packs do
	-- 카드 어디를 눌러도 바로 로블록스 결제 창이 열립니다
	local card = button(frame, { Position = UDim2.fromOffset(28 + (i - 1) * 226, 106), Size = UDim2.fromOffset(212, 268), Text = "", BackgroundColor3 = CARD }, function()
		Remote:FireServer("Gems", pack.Id)
	end)
	local stroke = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = LINE, Thickness = 2 }, card)
	local tag = text(card, { Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 26), TextSize = 16 })
	text(card, { Position = UDim2.fromOffset(6, 42), Size = UDim2.new(1, -12, 0, 76), Text = string.rep("💎", i), TextSize = 50 })
	text(card, { Position = UDim2.fromOffset(6, 124), Size = UDim2.new(1, -12, 0, 50), Text = "보석 " .. pack.Gems .. "개", TextSize = 29, Font = Enum.Font.GothamBlack })
	local price = text(card, { Position = UDim2.new(0, 12, 1, -76), Size = UDim2.new(1, -24, 0, 64), BackgroundTransparency = 0, BackgroundColor3 = PINK, TextColor3 = WHITE, TextSize = 24, Font = Enum.Font.GothamBlack,
		Text = Shop.robux(pack.Robux) .. (if pack.Product == 0 and not RunService:IsStudio() then " (준비 중)" else "") })
	round(price, 10)
	cards[i] = { pack = pack, stroke = stroke, tag = tag }
end
text(frame, { Position = UDim2.fromOffset(28, 382), Size = UDim2.fromOffset(664, 28), Text = "누르면 로블록스 결제 창이 열려요. 산 보석은 바로 들어와요.", TextSize = 15, Font = Enum.Font.GothamMedium, TextColor3 = MUTED })

local function paint()
	local gems = player:GetAttribute("Gems") or 0
	local missing = math.max(0, target - gems)
	if target > 0 and missing == 0 then
		frame.Visible = false -- 모자란 만큼 채웠으니 사려던 화면으로 돌아갑니다
		return
	end
	have.Text = Ui.t("보석 " .. gems .. "개")
	message.Text = Ui.t(if missing > 0 then "보석이 " .. missing .. "개 더 필요해요" else "마음에 드는 묶음을 누르세요")
	message.TextColor3 = if missing > 0 then GOLD else PAPER
	local fit = false
	for _, card in cards do
		local enough = missing > 0 and not fit and card.pack.Gems >= missing
		fit = fit or enough
		local extra = bonus(card.pack)
		card.tag.Text = Ui.t(if enough then "이 묶음이면 충분해요" elseif extra > 0 then extra .. "% 더 드려요" else "")
		card.tag.TextColor3 = if enough then GOLD else PINK
		card.stroke.Color = if enough then GOLD else LINE
	end
end

-- price: 사려던 물건의 보석 가격. 없으면 그냥 엽니다
function GemShop.open(price: number?)
	target = price or 0
	frame.Visible = true
	paint()
end

function GemShop.hide()
	frame.Visible = false
end

local paintAt, wasInMatch = 0, false
function GemShop.update(inMatch: boolean)
	if inMatch ~= wasInMatch then
		wasInMatch = inMatch
		GemShop.hide() -- 대전이 시작되거나 끝날 때 화면을 가리지 않게
	end
	if frame.Visible and os.clock() >= paintAt then
		paintAt = os.clock() + 0.1
		paint()
	end
end

return GemShop
