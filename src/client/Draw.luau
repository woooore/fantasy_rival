-- 뽑기 화면: 왼쪽은 결과와 버튼, 오른쪽은 모든 물건의 확률
-- 로블록스 규칙: 유료 뽑기는 사기 전에 나올 수 있는 물건과 확률을 모두 보여 줘야 합니다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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
local CARD = Color3.fromRGB(38, 35, 47)
local LEFT = Enum.TextXAlignment.Left

local Draw = {}
Draw.close = function() end

local small = Ui.touch -- 휴대폰에서는 창을 작게 짜서 그만큼 크게 키우고, 확률표는 단추로 엽니다
local showOdds = not small
local gui = Ui.screen("Draw", 6)
local frame = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = if small then UDim2.fromOffset(840, 474) else UDim2.fromOffset(1040, 620), BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true }, gui)
round(frame, 14)
Ui.panel(frame)
text(frame, { Position = UDim2.fromOffset(28, 18), Size = UDim2.fromOffset(300, 38), Text = "행운 뽑기", TextSize = 28, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = LEFT })
local purse = text(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -130, 0, 20), Size = UDim2.fromOffset(400, 38), TextColor3 = PAPER, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right })
button(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 20), Size = UDim2.fromOffset(84, 38), Text = "닫기", TextSize = 16, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Draw.close()
end)

---------------------------------------------------------------- 결과 카드
local header = text(frame, { Position = UDim2.fromOffset(28, 70), Size = UDim2.fromOffset(500, 26), TextSize = 17, TextXAlignment = LEFT, TextColor3 = MUTED })
local grid = make("Frame", { Position = UDim2.fromOffset(28, 96), Size = UDim2.fromOffset(500, 290), BackgroundTransparency = 1 }, frame)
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
	showOdds = not small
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
local pityBack = make("Frame", { Position = UDim2.fromOffset(28, 392), Size = UDim2.fromOffset(500, 20), BackgroundColor3 = CARD, BorderSizePixel = 0 }, frame)
round(pityBack, 6)
local pityFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, pityBack)
round(pityFill, 6)
local pityText = text(pityBack, { Size = UDim2.fromScale(1, 1), TextSize = 12, ZIndex = 2, TextStrokeTransparency = 0.5 })

---------------------------------------------------------------- 뽑기 버튼과 보석
local function drawButton(x: number, y: number, kind: string)
	return button(frame, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(245, 44), TextSize = 17 }, function()
		Remote:FireServer("Draw", kind)
	end)
end
local free = drawButton(28, 420, "Free")
local gold = drawButton(283, 420, "Gold")
local one = drawButton(28, 472, "Gems")
local ten = drawButton(283, 472, "Gems10")
gold.Text = Ui.t("골드 " .. Config.Draw.Gold .. "으로 1번")
one.Text = Ui.t("보석 " .. Config.Draw.Gems .. "으로 1번")
ten.Text = Ui.t("보석 " .. Config.Draw.Gems10 .. "으로 10번")
one.BackgroundColor3, ten.BackgroundColor3 = GEM, GEM
local limited = text(frame, { Position = UDim2.fromOffset(28, 472), Size = UDim2.fromOffset(500, 46), TextSize = 14, TextWrapped = true, TextColor3 = MUTED,
	Text = "이 계정에서는 보석 뽑기를 할 수 없어요. 상점에서 원하는 스킨을 보석으로 바로 살 수 있어요" })
for i, pack in Items.Packs do
	button(frame, {
		Position = if small then UDim2.fromOffset(548, 288 + (i - 1) * 60) else UDim2.fromOffset(28 + (i - 1) * 170, 534),
		Size = if small then UDim2.fromOffset(268, 52) else UDim2.fromOffset(160, 58), TextSize = 16, BackgroundColor3 = LINE, TextColor3 = PAPER,
		Text = "보석 " .. pack.Gems .. "개 충전\n" .. Shop.robux(pack.Robux) .. (if pack.Product == 0 and not RunService:IsStudio() then " (준비 중)" else ""),
	}, function()
		Remote:FireServer("Gems", pack.Id)
	end)
end

---------------------------------------------------------------- 확률표
local listTitle = text(frame, { Position = UDim2.fromOffset(556, 70), Size = UDim2.fromOffset(456, 26), Text = "나올 수 있는 스킨과 확률 (모두 더하면 100%)", TextSize = 17, TextXAlignment = LEFT, TextColor3 = MUTED })
local list = make("ScrollingFrame", { Position = UDim2.fromOffset(556, 102), Size = UDim2.fromOffset(460, 432), BackgroundColor3 = CARD, BorderSizePixel = 0, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, frame)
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
local listNote = text(frame, { Position = UDim2.fromOffset(556, 542), Size = UDim2.fromOffset(456, 54), TextSize = 13, TextWrapped = true, Font = Enum.Font.Gotham, TextColor3 = MUTED, TextXAlignment = LEFT,
	Text = "★은 공격 모션과 이펙트도 바뀌어요 (피해는 같음). 이미 가진 스킨도 나올 수 있고, 그때는 골드로 바꿔 드려요 (" .. table.concat(back, ", ") .. ")" })

-- 휴대폰 배치: 왼쪽은 결과 카드나 확률표, 오른쪽은 뽑기 단추
local odds: TextButton? = nil
if small then
	local function put(item: GuiObject, x: number, y: number, width: number, height: number)
		item.Position, item.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, height)
	end
	put(header, 24, 60, 500, 24)
	put(grid, 24, 88, 500, 302)
	put(pityBack, 24, 398, 500, 22)
	put(listTitle, 24, 60, 500, 24)
	put(list, 24, 88, 500, 302)
	for i, item in { free, gold, one, ten } do
		put(item, 548, 60 + (i - 1) * 56, 268, 48)
	end
	put(limited, 548, 172, 268, 104)
	odds = button(frame, { Position = UDim2.fromOffset(24, 426), Size = UDim2.fromOffset(500, 36), TextSize = 17, BackgroundColor3 = PAPER }, function()
		showOdds = not showOdds
	end)
	put(listNote, 24, 394, 500, 30)
	listNote.Text = Ui.t("중복은 골드로 바꿔 드려요 (" .. table.concat(back, ", ") .. ")")
	Ui.size(listNote, 15)
end

---------------------------------------------------------------- 갱신
function Draw.update(open: boolean)
	if open and not frame.Visible then
		showcase()
	end
	frame.Visible = open
	if not open then
		return
	end
	if odds then
		odds.Text = Ui.t(if showOdds then "결과 보기" else "나오는 스킨과 확률 보기")
		header.Visible, grid.Visible, pityBack.Visible = not showOdds, not showOdds, not showOdds
		listTitle.Visible, list.Visible, listNote.Visible = showOdds, showOdds, showOdds
	end
	local g, gems = player:GetAttribute("Gold") or 0, player:GetAttribute("Gems") or 0
	local pity = player:GetAttribute("Pity") or 0
	local target = Config.Draw.Pity
	pityFill.Size = UDim2.fromScale(math.clamp(pity / target, 0, 1), 1)
	pityText.Text = Ui.t(string.format("★ 전설 확정 천장까지 %d번 남음  (%d / %d)", math.max(1, target - pity), pity, target))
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
