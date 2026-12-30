-- 상점과 내 옷장 화면: 왼쪽은 입어보기, 오른쪽은 물건 목록. 옷장은 가진 것만 보여 주고 누르면 바로 입습니다
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local Items = require(ReplicatedStorage.Shared.Items)
local Ui = require(script.Parent.Ui)
local Remote = ReplicatedStorage.Remotes.Lobby
local player = Players.LocalPlayer

local make, round, text, button = Ui.make, Ui.round, Ui.text, Ui.button
local INK, PAPER, GOLD, MUTED, LINE = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED, Ui.LINE
local GREEN, CARD = Color3.fromRGB(120, 180, 125), Color3.fromRGB(38, 35, 47)
local LEFT = Enum.TextXAlignment.Left

local Shop = {}
-- 로벅스 모양(로블록스 글꼴에 들어 있음)과 가격
function Shop.robux(price: number): string
	return utf8.char(0xE002) .. " " .. price .. " 로벅스"
end
Shop.gems = function() end -- 보석 사기 화면 열기 (Menu에서 연결)

local function decode(name: string): any
	local ok, value = pcall(function()
		return HttpService:JSONDecode(player:GetAttribute(name) or "[]")
	end)
	return if ok and type(value) == "table" then value else {}
end

---------------------------------------------------------------- 마네킹
-- 손을 얼마나 들고 있을지 (오른손, 왼손)
local HOLD = { Warrior = { 65, 0 }, Archer = { 20, 80 }, Rogue = { 35, 35 }, Mage = { 75, 0 } }
local function mannequin(class: string): Model
	local model = Instance.new("Model")
	local cloth, skin = Color3.fromRGB(74, 70, 88), Color3.fromRGB(225, 185, 150)
	local function limb(name: string, size: Vector3, position: Vector3, color: Color3, raise: number?)
		make("Part", { Name = name, Size = size, Color = color, Material = Enum.Material.SmoothPlastic, Anchored = true,
			CFrame = CFrame.new(position) * CFrame.Angles(math.rad(raise or 0), 0, 0) }, model)
	end
	limb("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 0, 0), cloth)
	model.HumanoidRootPart.Transparency = 1
	limb("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 1.6, 0), skin)
	limb("UpperTorso", Vector3.new(2, 1.6, 1), Vector3.new(0, 0.2, 0), cloth)
	limb("LowerTorso", Vector3.new(2, 0.4, 1), Vector3.new(0, -0.8, 0), cloth)
	for i, side in { "Right", "Left" } do
		local x = if side == "Right" then 1 else -1
		limb(side .. "UpperArm", Vector3.new(0.95, 1.1, 0.95), Vector3.new(x * 1.5, 0.4, 0), cloth)
		limb(side .. "LowerArm", Vector3.new(0.9, 0.9, 0.9), Vector3.new(x * 1.5, -0.5, 0), skin)
		limb(side .. "Hand", Vector3.new(0.85, 0.35, 0.85), Vector3.new(x * 1.5, -1.1, 0), skin, HOLD[class][i])
		limb(side .. "UpperLeg", Vector3.new(0.95, 1.1, 0.95), Vector3.new(x * 0.5, -1.5, 0), cloth)
		limb(side .. "LowerLeg", Vector3.new(0.9, 1, 0.9), Vector3.new(x * 0.5, -2.5, 0), cloth)
	end
	return model
end

local function viewport(parent: Instance, props: { [string]: any }): ViewportFrame
	local base = { BackgroundColor3 = Color3.fromRGB(58, 54, 72), BorderSizePixel = 0, Ambient = Color3.fromRGB(185, 180, 195), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(0.4, -1, 0.8) }
	for key, value in props do
		base[key] = value
	end
	local view = make("ViewportFrame", base, parent)
	round(view, 10)
	view.CurrentCamera = make("Camera", { FieldOfView = 40 }, view)
	return view
end

local function backdrop(style: string?): Color3
	local colors = style and Cosmetics.colors(style)
	return if colors then colors[2]:Lerp(Color3.new(), 0.55) else Color3.fromRGB(58, 54, 72)
end

-- 물건 하나만 보여 주는 작은 그림
local function thumbnail(view: ViewportFrame, item)
	local class = item.Class or (if item.Slot == "Shield" then "Warrior" else "Mage")
	local model = mannequin(class)
	Cosmetics.apply(model, class, { [item.Slot] = item.Id })
	local holder = model:FindFirstChild("Weapon") :: Model
	local camera = view.CurrentCamera :: Camera
	model.Parent = view
	if item.Slot == "Weapon" or item.Slot == "Shield" then
		local shield = item.Slot == "Shield"
		for _, part in holder:GetChildren() do
			if (part.Name:sub(1, 6) == "Shield") ~= shield then
				part:Destroy()
			end
		end
		holder.Parent = view
		model:Destroy()
		local center, size = holder:GetBoundingBox()
		local from = Vector3.new(if shield then -1 else 1, 0.15, -0.5).Unit
		camera.CFrame = CFrame.lookAt(center.Position + from * math.max(size.X, size.Y, size.Z) * 1.7, center.Position)
	else
		-- 들고 있는 지팡이는 치우고 해당 부위를 크게
		for _, name in { "Staff", "StaffRing", "Orb" } do
			local part = holder:FindFirstChild(name)
			if part then
				part:Destroy()
			end
		end
		local focus = if item.Slot == "Hat" then Vector3.new(0, 2, 0) elseif item.Slot == "Armor" then Vector3.new(0, -0.1, 0) else Vector3.new(0, -0.4, 0)
		local distance = if item.Slot == "Hat" then 6 elseif item.Slot == "Armor" then 7.5 else 9.5
		camera.CFrame = CFrame.lookAt(focus + Vector3.new(0.45, 0.2, -1).Unit * distance, focus)
	end
end

Shop.viewport, Shop.thumbnail = viewport, thumbnail

---------------------------------------------------------------- 틀
local gui = Ui.screen("Shop", 6)
local frame = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1040, 600), BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true }, gui)
round(frame, 14)
Ui.scaled(frame)
local closet = false -- 지금 옷장으로 열려 있는지
local title = text(frame, { Position = UDim2.fromOffset(28, 18), Size = UDim2.fromOffset(300, 38), TextSize = 28, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = LEFT })
local purse = text(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -130, 0, 20), Size = UDim2.fromOffset(400, 38), TextColor3 = GOLD, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right })
button(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 20), Size = UDim2.fromOffset(84, 38), Text = "닫기", TextSize = 16, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Shop.close()
end)

local slot, class = "Weapon", "Warrior"
local selected: any = Items.ById.Warrior_Aurora -- 옷장에서는 없을 수 있음

-- 입어보기
local big = viewport(frame, { Position = UDim2.fromOffset(28, 72), Size = UDim2.fromOffset(300, 350) })
local nameText = text(frame, { Position = UDim2.fromOffset(28, 430), Size = UDim2.fromOffset(300, 30), TextSize = 22, Font = Enum.Font.GothamBlack })
local note = text(frame, { Position = UDim2.fromOffset(28, 460), Size = UDim2.fromOffset(300, 22), TextSize = 14, Font = Enum.Font.Gotham, TextColor3 = MUTED })
local prices: { [string]: number } = {} -- 게임패스의 실제 가격

local function owns(item, mine): boolean
	return item.Gold == 0 or mine[item.Id] == true
end
local function priceText(item): string
	if item.Gold then
		return item.Gold .. " 골드"
	elseif item.Gems then
		return "보석 " .. item.Gems .. "개"
	end
	local price = Shop.robux(prices[item.Id] or item.Robux)
	return if item.Pass == 0 and not RunService:IsStudio() then price .. " (준비 중)" else price
end

local mineNow, wornNow = {}, {}
local function refresh()
	table.clear(mineNow)
	for _, id in decode("Owned") do
		mineNow[id] = true
	end
	wornNow = decode("Worn")
end
local function wearing(item): boolean
	return (wornNow[Items.key(item)] or (item.Gold == 0 and item.Id)) == item.Id
end
local action = button(frame, { Position = UDim2.fromOffset(28, 492), Size = UDim2.fromOffset(300, 54), TextSize = 21 }, function()
	Remote:FireServer(if owns(selected, mineNow) then "Equip" else "Buy", selected.Id)
end)
local gift = button(frame, { Position = UDim2.fromOffset(28, 554), Size = UDim2.fromOffset(300, 34), TextSize = 15 }, function()
	Remote:FireServer(if closet then "Undress" else "Gift")
end)

local shownKey = ""
local function paintBig()
	local look = Items.look(wornNow, class)
	if not closet then
		look[selected.Slot] = selected.Id
	end
	local key = class .. HttpService:JSONEncode(look)
	if key == shownKey then
		return
	end
	shownKey = key
	for _, child in big:GetChildren() do
		if child:IsA("Model") then
			child:Destroy()
		end
	end
	local model = mannequin(class)
	Cosmetics.apply(model, class, look)
	model.Parent = big
	local aura = look.Aura and Items.ById[look.Aura]
	big.BackgroundColor3 = backdrop((selected and selected.Style) or (aura and aura.Style))
end

---------------------------------------------------------------- 분류 탭
local slotTabs, classTabs = {}, {}
local function choose(nextSlot: string, nextClass: string, item: any?)
	slot, class = nextSlot, nextClass
	if item then
		selected = item
		return
	end
	if closet then
		-- 옷장에서는 지금 입고 있는 것부터 보여 줍니다
		selected = nil
		for _, other in Items.List do
			if other.Slot == slot and (not other.Class or other.Class == class) and owns(other, mineNow) and wearing(other) then
				selected = other
			end
		end
		return
	end
	-- 분류를 바꾸면 그 분류의 가장 화려한 물건을 먼저 보여 줍니다
	local best = nil
	for _, other in Items.List do
		if other.Slot == slot and (not other.Class or other.Class == class) and (not best or (other.Robux or 0) > (best.Robux or 0)) then
			best = other
		end
	end
	selected = best
end
for i, id in Items.Slots do
	slotTabs[id] = button(frame, { Position = UDim2.fromOffset(352 + (i - 1) * 132, 72), Size = UDim2.fromOffset(124, 42), Text = Items.SlotNames[id], TextSize = 18 }, function()
		choose(id, if id == "Shield" then "Warrior" else class)
	end)
end
for i, id in Config.Order do
	classTabs[id] = button(frame, { Position = UDim2.fromOffset(352 + (i - 1) * 108, 124), Size = UDim2.fromOffset(100, 32), Text = Config.Classes[id].Name, TextSize = 15 }, function()
		choose(slot, id, if slot ~= "Weapon" then selected else nil)
	end)
end
local classNote = text(frame, { Position = UDim2.fromOffset(796, 124), Size = UDim2.fromOffset(216, 32), TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Right, Text = "성능은 모두 같아요" })

-- 무엇으로 사는지에 따라 골라 보기
local filter = "All"
local filterTabs = {}
for i, info in { { "All", "전체" }, { "Pass", "로벅스" }, { "Gems", "보석" }, { "Gold", "골드" } } do
	filterTabs[info[1]] = button(frame, { Position = UDim2.fromOffset(352 + (i - 1) * 132, 166), Size = UDim2.fromOffset(124, 32), Text = info[2], TextSize = 15 }, function()
		filter = info[1]
	end)
end
local charge = button(frame, { Position = UDim2.fromOffset(880, 166), Size = UDim2.fromOffset(124, 32), Text = "보석 충전", TextSize = 15, BackgroundColor3 = Color3.fromRGB(110, 205, 255) }, function()
	Shop.gems()
end)

---------------------------------------------------------------- 목록
local list = make("ScrollingFrame", { Position = UDim2.fromOffset(348, 208), Size = UDim2.fromOffset(672, 380), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, frame)
make("UIGridLayout", { CellSize = UDim2.fromOffset(208, 200), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, list)
make("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, list)
local empty = text(frame, { Position = UDim2.fromOffset(348, 340), Size = UDim2.fromOffset(672, 40), Text = "여기에는 아직 없어요", TextColor3 = MUTED, Visible = false })
local tiles = {}

local function build()
	for i, item in Items.List do
		local tile = make("TextButton", { LayoutOrder = i + (if item.Gold == 0 then 0 elseif item.Pass then 1000 elseif item.Gems then 2000 else 3000), BackgroundColor3 = CARD, Text = "", BorderSizePixel = 0, AutoButtonColor = false, Visible = false }, list)
		round(tile, 12)
		local stroke = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = LINE }, tile)
		local view = viewport(tile, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 128), BackgroundColor3 = backdrop(item.Style) })
		-- 그림은 한꺼번에 만들면 멈칫하므로 조금씩 나눠 만듭니다
		task.delay((i // 6) * 0.04, thumbnail, view, item)
		text(tile, { Position = UDim2.fromOffset(12, 140), Size = UDim2.new(1, -24, 0, 26), Text = item.Name, TextSize = 16, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd })
		local price = text(tile, { Position = UDim2.fromOffset(12, 166), Size = UDim2.new(1, -24, 0, 24), TextSize = 15, TextXAlignment = LEFT })
		tile.Activated:Connect(function()
			choose(item.Slot, item.Class or (if item.Slot == "Shield" then "Warrior" else class), item)
			if closet and not (item.Slot == "Weapon" and wearing(item)) then
				Remote:FireServer("Equip", item.Id)
			end
		end)
		tiles[i] = { item = item, frame = tile, price = price, stroke = stroke }
	end
	task.spawn(function()
		for _, item in Items.List do
			if item.Pass and item.Pass > 0 then
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(item.Pass, Enum.InfoType.GamePass)
				end)
				if ok and info.PriceInRobux then
					prices[item.Id] = info.PriceInRobux
				end
			end
		end
	end)
end

---------------------------------------------------------------- 갱신
local paintAt = 0
function Shop.open(pickedClass: string, asCloset: boolean)
	if frame.Visible and closet == asCloset then
		return
	end
	closet = asCloset
	refresh()
	title.Text = if closet then "내 옷장" else "상점"
	empty.Text = if closet then "아직 없어요. 상점이나 뽑기에서 얻을 수 있어요" else "여기에는 아직 없어요"
	charge.Visible = not closet
	for _, tab in filterTabs do
		tab.Visible = not closet
	end
	-- 옷장에는 고르는 줄이 하나 적어 목록을 더 크게 보여 줍니다
	list.Position = UDim2.fromOffset(348, if closet then 166 else 208)
	list.Size = UDim2.fromOffset(672, if closet then 422 else 380)
	if #tiles == 0 then
		build() -- 처음 열 때만 만듭니다
	end
	choose(slot, if slot == "Shield" then "Warrior" else pickedClass)
	paintAt = 0
	frame.Visible = true
end
function Shop.hide()
	frame.Visible = false
end
Shop.close = Shop.hide

function Shop.update()
	if not frame.Visible then
		return
	end
	local a = math.sin(os.clock() * 0.7) * 0.9
	local camera = big.CurrentCamera :: Camera
	local far = if class == "Warrior" then 14.5 else 11.5 -- 긴 칼이 화면 밖으로 나가지 않게
	camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * far, 1.6, -math.cos(a) * far), Vector3.new(0, 0.4, 0))
	if os.clock() < paintAt then
		return
	end
	paintAt = os.clock() + 0.1

	refresh()
	local gold = player:GetAttribute("Gold") or 0
	local gems = player:GetAttribute("Gems") or 0
	purse.Text = "골드 " .. gold .. "    보석 " .. gems
	for id, tab in slotTabs do
		tab.BackgroundColor3 = if id == slot then GOLD else LINE
		tab.TextColor3 = if id == slot then INK else PAPER
	end
	for id, tab in classTabs do
		tab.Visible = slot ~= "Shield"
		tab.BackgroundColor3 = if id == class then PAPER else CARD
		tab.TextColor3 = if id == class then INK else PAPER
	end
	classNote.Text = if slot == "Shield" then "방패는 전사만 들어요" elseif closet then "누르면 바로 입어요" else "성능은 모두 같아요"
	for id, tab in filterTabs do
		tab.BackgroundColor3 = if id == filter then PAPER else CARD
		tab.TextColor3 = if id == filter then INK else PAPER
	end
	empty.Visible = true
	for _, tile in tiles do
		local item = tile.item
		tile.frame.Visible = item.Slot == slot and (not item.Class or item.Class == class)
			and (if closet then owns(item, mineNow) else filter == "All" or item[filter] ~= nil)
		if tile.frame.Visible then
			empty.Visible = false
		end
		local on = wearing(item)
		tile.price.Text = if on then "장착 중" elseif owns(item, mineNow) then "보유" else (if item.Draw then Items.Rarities[item.Draw].Name .. "  " else "") .. priceText(item)
		tile.price.TextColor3 = if on then GREEN elseif owns(item, mineNow) then MUTED elseif item.Draw then Items.Rarities[item.Draw].Color else GOLD
		tile.stroke.Color = if item == selected then GOLD else LINE
		tile.stroke.Thickness = if item == selected then 3 else 1
	end

	action.Visible = selected ~= nil
	if closet then
		gift.Text = "무기만 남기고 모두 벗기"
		gift.BackgroundColor3, gift.TextColor3 = LINE, PAPER
	end
	if not selected then
		nameText.Text = "아무것도 안 입었어요"
		note.Text = "오른쪽에서 골라 보세요"
		paintBig()
		return
	end
	local has = owns(selected, mineNow)
	local on = wearing(selected)
	nameText.Text = selected.Name
	note.Text = if selected.Pass == 0 and not has and RunService:IsStudio() then "상품 ID가 아직 없어 시험용으로 지급돼요" elseif player:GetAttribute("SaveOn") == false then "저장이 꺼져 있어 나가면 처음으로 돌아가요" elseif selected.Effect then "공격 모션과 이펙트도 바뀌어요 (피해는 같음)" elseif selected.Draw then "뽑기에서도 나와요. 겉모습만 바뀌어요" else "겉모습만 바뀌어요"
	local afford = if selected.Gold then gold >= selected.Gold elseif selected.Gems then gems >= selected.Gems else true
	action.Text = if on then (if selected.Slot == "Weapon" then "장착 중" else "벗기") elseif has then "장착하기" else priceText(selected)
	action.BackgroundColor3 = if on then GREEN elseif has then PAPER elseif afford then GOLD else LINE
	action.TextColor3 = if has or afford then INK else MUTED
	if closet then
		paintBig()
		return
	end
	local given = (player:GetAttribute("GiftDay") or 0) >= os.time() // 86400
	gift.Text = if given then "오늘 선물을 받았어요" else "매일 무료 선물 (" .. Config.Economy.DailyGift .. "골드)"
	gift.BackgroundColor3 = if given then CARD else LINE
	gift.TextColor3 = if given then MUTED else PAPER
	paintBig()
end

return Shop
