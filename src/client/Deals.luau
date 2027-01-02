-- 오늘의 특가: 대기실 오른쪽의 반짝이는 카드와, 누르면 열리는 창. 날마다 물건 세 개가 바뀌고 그날만 쌉니다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Shop = require(script.Parent.Shop)
local Ui = require(script.Parent.Ui)
local Remote = ReplicatedStorage.Remotes.Lobby
local player = Players.LocalPlayer

local make, round, text, button = Ui.make, Ui.round, Ui.text, Ui.button
local INK, PAPER, GOLD, MUTED, LINE = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED, Ui.LINE
local PINK, CARD = Color3.fromRGB(240, 88, 165), Color3.fromRGB(38, 35, 47)
local GREEN = Color3.fromRGB(120, 180, 125)
local RED = Color3.fromRGB(232, 62, 62)
local WHITE = Color3.new(1, 1, 1)
local LEFT = Enum.TextXAlignment.Left
local DAY = 86400

local Deals = {}
Deals.close = function() end

-- 다음 특가로 바뀔 때까지 남은 시간 (시:분:초)
local function clock(): string
	local left = DAY - math.floor(Workspace:GetServerTimeNow()) % DAY
	return string.format("%02d:%02d:%02d", left // 3600, left // 60 % 60, left % 60)
end

local function percent(parent: Instance, props: { [string]: any }): TextLabel
	local base = { BackgroundTransparency = 0, BackgroundColor3 = RED, TextColor3 = WHITE, Font = Enum.Font.GothamBlack, ZIndex = 3 }
	for key, value in props do
		base[key] = value
	end
	local label = text(parent, base)
	round(label, 8)
	return label
end

---------------------------------------------------------------- 대기실 오른쪽 카드
local badge: any = nil
function Deals.card(parent: Instance, position: UDim2, size: UDim2, onClick: () -> ())
	local card = button(parent, { Position = position, Size = size, Text = "", BackgroundColor3 = PINK }, onClick)
	local stroke = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = GOLD, Thickness = 3 }, card)
	local views = {}
	for i = 1, #Items.RarityOrder do
		views[i] = Shop.viewport(card, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(0, 84, 1, -16), Visible = false })
	end
	text(card, { Position = UDim2.fromOffset(98, 8), Size = UDim2.new(1, -104, 0, 30), Text = "오늘만 특가!", TextSize = 19, Font = Enum.Font.GothamBlack, TextColor3 = WHITE })
	local off = percent(card, { Position = UDim2.fromOffset(104, 40), Size = UDim2.new(1, -116, 0, 32), TextSize = 23 })
	local left = text(card, { Position = UDim2.fromOffset(98, 75), Size = UDim2.new(1, -104, 0, 22), TextSize = 16, TextColor3 = WHITE })
	badge = { card = card, stroke = stroke, views = views, off = off, left = left }
end

---------------------------------------------------------------- 창
local gui = Ui.screen("Deals", 6)
local frame = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(760, 446), BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true }, gui)
round(frame, 16)
Ui.panel(frame)
make("UIStroke", { Color = PINK, Thickness = 3 }, frame)
text(frame, { Position = UDim2.fromOffset(28, 16), Size = UDim2.fromOffset(190, 42), Text = "오늘의 특가", TextSize = 29, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = LEFT })
local timer = text(frame, { Position = UDim2.fromOffset(222, 20), Size = UDim2.fromOffset(200, 36), TextSize = 17, TextColor3 = WHITE, BackgroundTransparency = 0, BackgroundColor3 = RED })
round(timer, 9)
local purse = text(frame, { Position = UDim2.fromOffset(434, 18), Size = UDim2.fromOffset(176, 40), TextSize = 18, TextXAlignment = Enum.TextXAlignment.Right })
button(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 18), Size = UDim2.fromOffset(104, 40), Text = "닫기", TextSize = 18, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Deals.close()
end)

local cards = {}
for i, rarity in Items.RarityOrder do
	local color = Items.Rarities[rarity].Color
	local slot: any = {}
	-- 카드 어디를 눌러도 삽니다
	local card = button(frame, { Position = UDim2.fromOffset(28 + (i - 1) * 238, 72), Size = UDim2.fromOffset(228, 282), Text = "", BackgroundColor3 = CARD }, function()
		if slot.item and not slot.mine then
			Shop.buy(slot.item)
		end
	end)
	make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = color, Thickness = 2 }, card)
	slot.view = Shop.viewport(card, { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(208, 126) })
	slot.off = percent(card, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(74, 34), TextSize = 22 })
	slot.kind = text(card, { Position = UDim2.fromOffset(10, 142), Size = UDim2.fromOffset(208, 20), TextSize = 15, TextColor3 = color })
	slot.name = text(card, { Position = UDim2.fromOffset(6, 162), Size = UDim2.fromOffset(216, 28), TextSize = 20, Font = Enum.Font.GothamBlack })
	slot.old = text(card, { Position = UDim2.fromOffset(10, 192), Size = UDim2.fromOffset(208, 22), TextSize = 17, TextColor3 = MUTED, RichText = true })
	slot.price = text(card, { Position = UDim2.fromOffset(12, 220), Size = UDim2.fromOffset(204, 50), BackgroundTransparency = 0, TextSize = 24, Font = Enum.Font.GothamBlack })
	round(slot.price, 10)
	cards[i] = slot
end

-- 아래 띠: 스타터 팩을 아직 안 샀으면 스타터 팩, 샀으면 보석 사기
local strip = button(frame, { Position = UDim2.fromOffset(28, 366), Size = UDim2.fromOffset(704, 62), TextSize = 19, BackgroundColor3 = PINK, TextColor3 = WHITE }, function()
	if player:GetAttribute("StarterOwned") then
		Shop.gems()
	else
		Remote:FireServer("Buy", Items.StarterPack.Id)
	end
end)

---------------------------------------------------------------- 갱신
local shownDay, paintAt = -1, 0
local function today(): number
	return Workspace:GetServerTimeNow() // DAY
end

local function fill(day: number)
	shownDay = day
	for i, item in Items.deals(day) do
		local price, off = Items.price(item, day)
		local slot = cards[i]
		slot.item, slot.cost = item, price
		slot.off.Text = "-" .. off .. "%"
		slot.kind.Text = Ui.t(Items.Rarities[item.Draw].Name .. "  " .. (if item.Class then Config.Classes[item.Class].Name .. "  " else "") .. Items.SlotNames[item.Slot])
		slot.name.Text = Ui.t(item.Name)
		slot.old.Text = "<s>💎 " .. item.Gems .. "</s>"
		Shop.thumbnail(slot.view, item)
		if badge then
			Shop.thumbnail(badge.views[i], item)
		end
	end
end

function Deals.update(open: boolean, inMatch: boolean)
	frame.Visible = open
	if inMatch or not player:GetAttribute("Owned") then
		return
	end
	local day = today()
	if day ~= shownDay then
		fill(day)
	end
	if badge then
		local t = os.clock()
		local glow = math.sin(t * 5) * 0.5 + 0.5
		badge.card.BackgroundColor3 = PINK:Lerp(Color3.fromRGB(150, 60, 225), glow)
		badge.stroke.Thickness = 2 + glow * 3
		local now = math.floor(t / 2.5) % #cards + 1 -- 세 물건을 번갈아 보여 줍니다
		for i, view in badge.views do
			view.Visible = i == now
		end
		badge.off.Text = cards[now].off.Text
		badge.left.Text = "⏰ " .. clock()
	end
	if not open or os.clock() < paintAt then
		return
	end
	paintAt = os.clock() + 0.1
	local gems = player:GetAttribute("Gems") or 0
	timer.Text = Ui.t("남은 시간  " .. clock())
	purse.Text = Ui.t("보석 " .. gems .. "개")
	for _, slot in cards do
		slot.mine = Shop.owned(slot.item)
		slot.price.Text = Ui.t(if slot.mine then "보유" else "💎 " .. slot.cost)
		slot.price.BackgroundColor3 = if slot.mine then GREEN else GOLD
		slot.price.TextColor3 = INK
	end
	strip.Text = Ui.t(if player:GetAttribute("StarterOwned") then "💎 보석 사기"
		else "🔥 첫 결제 스타터 팩 (형광봉+방패+150보석)  " .. Shop.robux(Items.StarterPack.Robux))
end

return Deals
