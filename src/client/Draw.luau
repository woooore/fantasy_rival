-- 뽑기 화면: 왼쪽은 나오는 스킨과 결과, 오른쪽은 뽑기와 보석 사기 단추
-- 로블록스 규칙: 유료 뽑기는 뽑기 전에 확률이 보여야 합니다. 등급 확률은 늘 보이고, 물건마다의 확률은 '확률 자세히 보기'로 엽니다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Shop = require(script.Parent.Shop)
local Ui = require(script.Parent.Ui)
local Remote = ReplicatedStorage.Remotes.Lobby
local player = Players.LocalPlayer

local make, round, text, button = Ui.make, Ui.round, Ui.text, Ui.button
local INK, PAPER, GOLD, MUTED, LINE = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED, Ui.LINE
local GEM = Color3.fromRGB(110, 205, 255)
local PINK = Color3.fromRGB(240, 88, 165)
local CARD = Color3.fromRGB(38, 35, 47)
local LEFT = Enum.TextXAlignment.Left

local Draw = {}
Draw.close = function() end

local showOdds = false -- 확률표를 펼쳤는지
local gui = Ui.screen("Draw", 6)
local frame = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(840, 474), BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true }, gui)
round(frame, 14)
Ui.panel(frame)
text(frame, { Position = UDim2.fromOffset(24, 14), Size = UDim2.fromOffset(300, 38), Text = "행운 뽑기", TextSize = 28, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = LEFT })
local purse = text(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -126, 0, 14), Size = UDim2.fromOffset(360, 38), TextColor3 = PAPER, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right })
button(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 14), Size = UDim2.fromOffset(84, 38), Text = "닫기", TextSize = 16, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Draw.close()
end)

-- 뽑는 화면과 확률표를 번갈아 보여 줍니다
local function page(): Frame
	return make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, frame)
end
local main, oddsPage = page(), page()

---------------------------------------------------------------- 결과 카드
local header = text(main, { Position = UDim2.fromOffset(24, 60), Size = UDim2.fromOffset(500, 24), TextSize = 17, TextXAlignment = LEFT, TextColor3 = MUTED })
local grid = make("Frame", { Position = UDim2.fromOffset(24, 88), Size = UDim2.fromOffset(500, 302), BackgroundTransparency = 1 }, main)
local showId = 0

local function card(index: number, item, note: string, delay: number, id: number)
	local color = Items.Rarities[item.Draw].Color
	local box = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(94, 146), BackgroundColor3 = CARD, BorderSizePixel = 0, Visible = false,
		Position = UDim2.fromOffset(47 + ((index - 1) % 5) * 101, 73 + ((index - 1) // 5) * 156),
	}, grid)
	round(box, 10)
	make("UIStroke", { Color = color, Thickness = 2 }, box)
	local view = Shop.viewport(box, { Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 0, 84), BackgroundColor3 = color:Lerp(Color3.new(), 0.6) })
	Shop.thumbnail(view, item)
	text(box, { Position = UDim2.fromOffset(4, 92), Size = UDim2.new(1, -8, 0, 32), Text = item.Name, TextSize = 13, TextWrapped = true })
	text(box, { Position = UDim2.fromOffset(4, 124), Size = UDim2.new(1, -8, 0, 18), Text = note, TextSize = 12, TextColor3 = color })
	local scale = make("UIScale", { Scale = 0.4 }, box)
	task.delay(delay, function()
		if id == showId then
			box.Visible = true
			TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end)
end

local function reset(title: string): number
	showId += 1
	header.Text = Ui.t(title)
	grid:ClearAllChildren()
	return showId
end

local function showcase()
	local id = reset("이런 스킨이 나와요")
	local index = 0
	for _, rarity in { "Legendary", "Epic" } do
		for _, item in Items.Pool do
			if item.Draw == rarity and index < 10 then
				index += 1
				card(index, item, Items.Rarities[rarity].Name, 0, id)
			end
		end
	end
end

-- 서버가 뽑은 결과를 보여 줍니다
function Draw.drawn(results: any)
	showOdds = false
	local id = reset("뽑기 결과")
	for i, result in results do
		local item = Items.ById[result.id]
		local label = if result.back then "중복 +" .. result.back .. "골드"
			elseif result.pity then "★ 천장 확정!"
			else Items.Rarities[item.Draw].Name .. " 획득!"
		card(i, item, label, (i - 1) * 0.12, id)
	end
end

---------------------------------------------------------------- 전설 확정 천장 게이지
local pityBack = make("Frame", { Position = UDim2.fromOffset(24, 396), Size = UDim2.fromOffset(500, 22), BackgroundColor3 = CARD, BorderSizePixel = 0 }, main)
round(pityBack, 6)
local pityFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, pityBack)
round(pityFill, 6)
local pityText = text(pityBack, { Size = UDim2.fromScale(1, 1), TextSize = 12, ZIndex = 2, TextStrokeTransparency = 0.5 })

---------------------------------------------------------------- 뽑기 단추와 보석 사기
local function drawButton(y: number, height: number, kind: string, price: number?)
	return button(main, { Position = UDim2.fromOffset(548, y), Size = UDim2.fromOffset(268, height), TextSize = 20 }, function()
		if price and (player:GetAttribute("Gems") or 0) < price then
			Shop.gems(price) -- 모자라면 바로 보석 사기 창으로
		else
			Remote:FireServer("Draw", kind)
		end
	end)
end
local free = drawButton(62, 60, "Free")
local gold = drawButton(135, 60, "Gold")
local one = drawButton(208, 76, "Gems", Config.Draw.Gems)
local ten = drawButton(297, 76, "Gems10", Config.Draw.Gems10)
gold.Text = Ui.t("골드 " .. Config.Draw.Gold .. "으로 1번")
one.Text = Ui.t("보석 " .. Config.Draw.Gems .. "으로 1번")
ten.Text = Ui.t("보석 " .. Config.Draw.Gems10 .. "으로 10번")
one.BackgroundColor3, ten.BackgroundColor3 = GEM, GEM
local limited = text(main, { Position = UDim2.fromOffset(548, 208), Size = UDim2.fromOffset(268, 165), TextSize = 16, TextWrapped = true, TextColor3 = MUTED,
	Text = "이 계정에서는 보석 뽑기를 할 수 없어요. 상점에서 원하는 스킨을 보석으로 바로 살 수 있어요" })
button(main, { Position = UDim2.fromOffset(548, 386), Size = UDim2.fromOffset(268, 72), Text = "보석 사기", TextSize = 24, BackgroundColor3 = PINK, TextColor3 = Color3.new(1, 1, 1) }, function()
	Shop.gems()
end)

---------------------------------------------------------------- 등급 확률 (뽑기 전에 늘 보입니다)
local tiers = {}
for i, rarity in Items.RarityOrder do
	tiers[rarity] = text(main, { Position = UDim2.fromOffset(24 + (i - 1) * 100, 424), Size = UDim2.fromOffset(96, 34), TextSize = 17, TextColor3 = Items.Rarities[rarity].Color, TextXAlignment = LEFT })
end
button(main, { Position = UDim2.fromOffset(334, 424), Size = UDim2.fromOffset(190, 34), Text = "확률 자세히 보기", TextSize = 16, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	showOdds = true
end)

---------------------------------------------------------------- 확률표
text(oddsPage, { Position = UDim2.fromOffset(24, 60), Size = UDim2.fromOffset(792, 24), Text = "나올 수 있는 스킨과 확률 (모두 더하면 100%)", TextSize = 17, TextXAlignment = LEFT, TextColor3 = MUTED })
local list = make("ScrollingFrame", { Position = UDim2.fromOffset(24, 88), Size = UDim2.fromOffset(792, 308), BackgroundColor3 = CARD, BorderSizePixel = 0, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, oddsPage)
round(list, 10)
make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)
local order = 0
for _, rarity in Items.RarityOrder do
	local info = Items.Rarities[rarity]
	order += 1
	text(list, { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 34), Text = "   " .. info.Name .. "  합계 " .. info.Chance .. "%" .. (if rarity == "Legendary" then "  (" .. Config.Draw.Pity .. "번째까지 안 나오면 전설 확정)" else ""), TextSize = 17, TextColor3 = info.Color, TextXAlignment = LEFT })
	for _, item in Items.Pool do
		if item.Draw == rarity then
			order += 1
			local row = make("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 25), BackgroundTransparency = 1 }, list)
			local kind = Items.SlotNames[item.Slot] .. (if item.Class then ", " .. Config.Classes[item.Class].Name else "")
			text(row, { Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -110, 1, 0), Text = (if item.Effect then "★ " else "") .. item.Name .. "  (" .. kind .. ")", TextSize = 15, Font = Enum.Font.GothamMedium, TextXAlignment = LEFT })
			text(row, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 0), Size = UDim2.new(0, 80, 1, 0), Text = string.format("%.3f%%", item.Chance), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right })
		end
	end
end
local back = {}
for _, rarity in Items.RarityOrder do
	table.insert(back, Items.Rarities[rarity].Name .. " " .. Items.Rarities[rarity].Back)
end
text(oddsPage, { Position = UDim2.fromOffset(24, 402), Size = UDim2.fromOffset(610, 60), TextSize = 14, TextWrapped = true, Font = Enum.Font.Gotham, TextColor3 = MUTED, TextXAlignment = LEFT,
	Text = "★은 공격 모션과 이펙트도 바뀌어요 (피해는 같음). 이미 가진 스킨도 나올 수 있고, 그때는 골드로 바꿔 드려요 (" .. table.concat(back, ", ") .. "). 확률은 소수점 셋째 자리에서 반올림했어요" })
button(oddsPage, { Position = UDim2.fromOffset(648, 406), Size = UDim2.fromOffset(168, 52), Text = "뽑기로 돌아가기", TextSize = 18 }, function()
	showOdds = false
end)

---------------------------------------------------------------- 갱신
function Draw.update(open: boolean)
	if open and not frame.Visible then
		showOdds = false
		showcase()
	end
	frame.Visible = open
	if not open then
		return
	end
	main.Visible, oddsPage.Visible = not showOdds, showOdds
	local g, gems = player:GetAttribute("Gold") or 0, player:GetAttribute("Gems") or 0
	local pity = player:GetAttribute("Pity") or 0
	local target = Config.Draw.Pity
	pityFill.Size = UDim2.fromScale(math.clamp(pity / target, 0, 1), 1)
	pityText.Text = Ui.t(string.format("★ 전설 확정 천장까지 %d번 남음  (%d / %d)", math.max(1, target - pity), pity, target))
	-- 천장이 다 차면 다음 한 번은 확률이 달라지므로 그대로 보여 줍니다
	local sure = pity + 1 >= target
	for rarity, label in tiers do
		local info = Items.Rarities[rarity]
		label.Text = Ui.t(info.Name .. " " .. (if not sure then info.Chance elseif rarity == "Legendary" then 100 else 0) .. "%")
	end
	purse.Text = Ui.t("골드 " .. g .. "    보석 " .. gems)
	local used = (player:GetAttribute("DrawDay") or 0) >= os.time() // 86400
	free.Text = Ui.t(if used then "오늘 무료 뽑기를 했어요" else "오늘의 무료 뽑기!")
	free.BackgroundColor3 = if used then LINE else GOLD
	free.TextColor3 = if used then MUTED else INK
	gold.BackgroundColor3 = if g >= Config.Draw.Gold then GOLD else LINE
	gold.TextColor3 = if g >= Config.Draw.Gold then INK else MUTED
	local blocked = player:GetAttribute("DrawLimited") ~= false
	one.Visible, ten.Visible, limited.Visible = not blocked, not blocked, blocked
end

return Draw
