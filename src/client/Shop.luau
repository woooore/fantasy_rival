-- 상점과 내 옷장 화면: 입어보기, 하루 1판 무료 스킨 체험, 99로벅스 스타터 팩, 체험 종료 후 구매 제안 팝업
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local Items = require(ReplicatedStorage.Shared.Items)
local Ui = require(script.Parent.Ui)
local Remote = ReplicatedStorage.Remotes.Lobby
local player = Players.LocalPlayer

local make, round, text, button = Ui.make, Ui.round, Ui.text, Ui.button
local INK, PAPER, GOLD, MUTED, LINE = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED, Ui.LINE
local GREEN, CARD = Color3.fromRGB(120, 180, 125), Color3.fromRGB(38, 35, 47)
local PINK = Color3.fromRGB(240, 88, 165)
local LEFT = Enum.TextXAlignment.Left

local Shop = {}
function Shop.robux(price: number): string
	return utf8.char(0xE002) .. " " .. price .. " 로벅스"
end
Shop.gems = function(_price: number?) end -- 보석 사기 창 열기 (Menu에서 연결). price: 사려던 물건의 보석 가격
Shop.onPickClass = function(_class: string) end

local function decode(name: string): any
	local ok, value = pcall(function()
		return HttpService:JSONDecode(player:GetAttribute(name) or "[]")
	end)
	return if ok and type(value) == "table" then value else {}
end

-- 지금 이 물건의 보석 가격과 오늘의 특가 할인율 (특가가 아니면 nil)
local function gemPrice(item): (number, number?)
	return Items.price(item, Workspace:GetServerTimeNow() // 86400)
end

---------------------------------------------------------------- 마네킹
local HOLD = { Warrior = { 65, 0 }, Archer = { 20, 80 }, Rogue = { 35, 35 }, Mage = { 75, 0 }, Pirate = { 65, 85 } }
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
	for _, child in view:GetChildren() do
		if not child:IsA("Camera") and not child:IsA("UICorner") then
			child:Destroy()
		end
	end
	local camera = view.CurrentCamera :: Camera
	if item.Slot == "Finisher" then
		local holder = Instance.new("Model")
		local root = make("Part", { Size = Vector3.one, Transparency = 1, Anchored = true, CFrame = CFrame.identity }, holder)
		Cosmetics.finisherPreview(holder, root, item)
		holder.Parent = view
		camera.CFrame = CFrame.lookAt(Vector3.new(3.2, 2.2, -5.8), Vector3.new(0, 0.2, 0))
		return
	end
	local class = item.Class or (if item.Slot == "Shield" then "Warrior" else "Mage")
	local model = mannequin(class)
	Cosmetics.apply(model, class, { [item.Slot] = item.Id })
	local holder = model:FindFirstChild("Weapon") :: Model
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

-- 킬로그에 넣는 작은 무기 그림: 무기를 옆으로 눕혀 끝이 오른쪽(쓰러진 사람)을 보게 합니다. 한 번 만든 것은 다시 씁니다
local icons: { [string]: { model: Model, axes: CFrame, width: number, height: number } } = {}
local function icon(view: ViewportFrame, item, aspect: number)
	local saved = icons[item.Id]
	if not saved then
		local body = mannequin(item.Class)
		Cosmetics.apply(body, item.Class, { Weapon = item.Id })
		-- 양손 무기는 한쪽만 그립니다. 활은 왼손에 들고, 피자는 왼손에 든 것을 위에서 내려다봅니다
		local pizza = item.Form == "Chef"
		local left = item.Class == "Archer" or pizza
		local hand = (body:FindFirstChild(if left then "LeftHand" else "RightHand") :: BasePart).CFrame
		local right = -hand.ZVector
		local up = if pizza then -hand.XVector else hand.YVector
		local axes = CFrame.fromMatrix(Vector3.zero, right, up)
		local model = body:FindFirstChild("Weapon") :: Model
		local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
		for _, part in model:GetChildren() do
			if not part:IsA("BasePart") or (part.Position.X < 0) ~= left or part.Name:sub(1, 3) == "Hat" then
				part:Destroy()
				continue
			end
			local at, half = axes:ToObjectSpace(part.CFrame), part.Size / 2
			local x, y, z = at.XVector * half.X, at.YVector * half.Y, at.ZVector * half.Z
			local reach = Vector3.new(math.abs(x.X) + math.abs(y.X) + math.abs(z.X), math.abs(x.Y) + math.abs(y.Y) + math.abs(z.Y), math.abs(x.Z) + math.abs(y.Z) + math.abs(z.Z))
			low, high = low:Min(at.Position - reach), high:Max(at.Position + reach)
		end
		model.Parent = nil
		body:Destroy()
		saved = { model = model, axes = axes * CFrame.new((low + high) / 2), width = high.X - low.X, height = high.Y - low.Y }
		icons[item.Id] = saved
	end
	saved.model:Clone().Parent = view
	local camera = view.CurrentCamera :: Camera
	camera.FieldOfView = 10
	local tall = math.max(saved.height, saved.width / aspect) * 1.08
	camera.CFrame = saved.axes * CFrame.new(0, 0, tall / 2 / math.tan(math.rad(5)))
end

Shop.viewport, Shop.thumbnail, Shop.icon = viewport, thumbnail, icon

---------------------------------------------------------------- 틀
-- 휴대폰에서는 창을 작게 짜서 그만큼 크게 키웁니다 (뒤의 네 값은 휴대폰용 자리와 크기)
local small = Ui.touch
local function place(x: number, y: number, width: number, height: number, x2: number, y2: number, width2: number, height2: number): (UDim2, UDim2)
	if small then
		return UDim2.fromOffset(x2, y2), UDim2.fromOffset(width2, height2)
	end
	return UDim2.fromOffset(x, y), UDim2.fromOffset(width, height)
end
local function put(item: GuiObject, ...: number)
	item.Position, item.Size = (place :: any)(...)
end
local gui = Ui.screen("Shop", 6)
local frame = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = if small then UDim2.fromOffset(860, 480) else UDim2.fromOffset(1040, 624), BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true }, gui)
round(frame, 14)
Ui.panel(frame)
local closet = false
local title = text(frame, { Position = UDim2.fromOffset(28, 16), Size = UDim2.fromOffset(260, 38), TextSize = 28, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = LEFT })
local starterBtn = button(frame, {
	Position = UDim2.fromOffset(210, 16), Size = UDim2.fromOffset(420, 40), TextSize = 15,
	BackgroundColor3 = PINK, TextColor3 = Color3.new(1, 1, 1),
	Text = "🔥 첫 결제 스타터 팩 (형광봉+방패+150보석)  " .. Shop.robux(Items.StarterPack.Robux),
}, function()
	Remote:FireServer("Buy", Items.StarterPack.Id)
end)
if small then
	put(starterBtn, 0, 0, 0, 0, 124, 12, 300, 40)
	starterBtn.Text = Ui.t("🔥 첫 결제 스타터 팩  " .. Shop.robux(Items.StarterPack.Robux))
end
local purse = text(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -124, 0, 18), Size = UDim2.fromOffset(280, 38), TextColor3 = GOLD, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Right })
button(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 18), Size = UDim2.fromOffset(84, 38), Text = "닫기", TextSize = 16, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Shop.close()
end)

local slot, class = "Weapon", "Warrior"
local selected: any = Items.ById.Warrior_Glowstick

-- 입어보기
local big = viewport(frame, { Position = UDim2.fromOffset(28, 70), Size = UDim2.fromOffset(300, 326) })
local nameText = text(frame, { Position = UDim2.fromOffset(28, 402), Size = UDim2.fromOffset(300, 28), TextSize = 21, Font = Enum.Font.GothamBlack })
local note = text(frame, { Position = UDim2.fromOffset(28, 430), Size = UDim2.fromOffset(300, 36), TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = MUTED, TextWrapped = true })
put(title, 28, 16, 260, 38, 20, 12, 110, 40)
put(big, 28, 70, 300, 326, 20, 62, 250, 196)
put(nameText, 28, 402, 300, 28, 20, 262, 250, 26)
put(note, 28, 430, 300, 36, 20, 288, 250, 36)
local prices: { [string]: number } = {}

local function owns(item, mine): boolean
	return item.Gold == 0 or mine[item.Id] == true
end
local function priceText(item): string
	if item.QuestReward then
		return "모험 퀘스트 보상"
	elseif item.Gold then
		return item.Gold .. " 골드"
	elseif item.Gems then
		local price, off = gemPrice(item)
		return (if off then "🔥 특가 " else "") .. "보석 " .. price .. "개"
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

-- 물건을 삽니다. 보석이 모자라면 보석 사기 창을 엽니다
function Shop.buy(item)
	local price, off = 0, nil
	if item.Gems then
		price, off = gemPrice(item)
	end
	if (player:GetAttribute("Gems") or 0) < price then
		Shop.gems(price)
	else
		Remote:FireServer(if off then "BuyDeal" else "Buy", item.Id)
	end
end
function Shop.owned(item): boolean
	return item.Gold == 0 or table.find(decode("Owned"), item.Id) ~= nil
end

local action = button(frame, { Position = UDim2.fromOffset(28, 472), Size = UDim2.fromOffset(300, 50), TextSize = 20 }, function()
	if not selected then
		return
	end
	if owns(selected, mineNow) then
		Remote:FireServer("Equip", selected.Id)
	else
		Shop.buy(selected)
	end
end)
local trialBtn = button(frame, { Position = UDim2.fromOffset(28, 528), Size = UDim2.fromOffset(300, 38), TextSize = 15, BackgroundColor3 = PINK, TextColor3 = Color3.new(1, 1, 1) }, function()
	if selected and selected.Slot == "Weapon" then
		if selected.Class then
			Shop.onPickClass(selected.Class)
		end
		Remote:FireServer("Trial", selected.Id)
	end
end)
local gift = button(frame, { Position = UDim2.fromOffset(28, 572), Size = UDim2.fromOffset(300, 34), TextSize = 14 }, function()
	Remote:FireServer(if closet then "Undress" else "Gift")
end)

put(action, 28, 472, 300, 50, 20, 328, 250, 50)
put(trialBtn, 28, 528, 300, 38, 20, 384, 250, 38)
put(gift, 28, 572, 300, 34, 20, 428, 250, 38)
trialBtn.TextWrapped = true
local shownKey = ""
local function paintBig()
	local look = Items.look(wornNow, class)
	if not closet and selected then
		look[selected.Slot] = selected.Id
	end
	local key = class .. HttpService:JSONEncode(look) .. tostring(selected and selected.Id)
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
	if selected and selected.Slot == "Finisher" then
		local holder = model:FindFirstChild("Weapon") :: Model?
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if holder and root then
			local prop = make("Part", { Size = Vector3.one, Transparency = 1, Anchored = true, CFrame = CFrame.new(2.6, 0, -0.5) }, holder)
			Cosmetics.finisherPreview(holder, prop, selected)
		end
	end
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
		selected = nil
		for _, other in Items.List do
			if other.Slot == slot and (not other.Class or other.Class == class) and owns(other, mineNow) and wearing(other) then
				selected = other
			end
		end
		return
	end
	local best = nil
	for _, other in Items.List do
		if other.Slot == slot and (not other.Class or other.Class == class) then
			local score = (if other.Form or other.ShotForm then 500 else 0) + (other.Robux or 0) + (if other.Draw == "Legendary" then 600 else 0)
			local bestScore = if best then (if best.Form or best.ShotForm then 500 else 0) + (best.Robux or 0) + (if best.Draw == "Legendary" then 600 else 0) else -1
			if score > bestScore then
				best = other
			end
		end
	end
	selected = best
end

for i, id in Items.Slots do
	slotTabs[id] = button(frame, { Position = UDim2.fromOffset(352 + (i - 1) * 112, 70), Size = UDim2.fromOffset(104, 42), Text = Items.SlotNames[id], TextSize = 16 }, function()
		choose(id, if id == "Shield" then "Warrior" else class)
	end)
	put(slotTabs[id], 352 + (i - 1) * 112, 70, 104, 42, 286 + (i - 1) * 93, 62, 87, 42)
end
for i, id in Config.Order do
	classTabs[id] = button(frame, { Position = UDim2.fromOffset(352 + (i - 1) * 108, 122), Size = UDim2.fromOffset(100, 32), Text = Config.Classes[id].Name, TextSize = 15 }, function()
		choose(slot, id, if slot ~= "Weapon" then selected else nil)
	end)
	put(classTabs[id], 352 + (i - 1) * 108, 122, 100, 32, 286 + (i - 1) * 93, 110, 87, 38)
end
local classNote = text(frame, { Position = UDim2.fromOffset(788, 122), Size = UDim2.fromOffset(224, 32), TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Right, Text = "외형만 바뀌고 피해량은 같아요" })

local filter = "All"
local filterTabs = {}
for i, info in { { "All", "전체" }, { "Pass", "로벅스" }, { "Gems", "보석" }, { "Gold", "골드" } } do
	filterTabs[info[1]] = button(frame, { Position = UDim2.fromOffset(352 + (i - 1) * 132, 164), Size = UDim2.fromOffset(124, 32), Text = info[2], TextSize = 15 }, function()
		filter = info[1]
	end)
end
local charge = button(frame, { Position = UDim2.fromOffset(880, 164), Size = UDim2.fromOffset(132, 32), Text = "보석 사기", TextSize = 15, BackgroundColor3 = PINK, TextColor3 = Color3.new(1, 1, 1) }, function()
	Shop.gems()
end)

put(charge, 880, 164, 132, 32, 711, 110, 133, 38)
classNote.Visible = not small -- 휴대폰은 자리가 좁아 가격 거르기와 안내 글을 뺍니다
---------------------------------------------------------------- 목록
local list = make("ScrollingFrame", { Position = UDim2.fromOffset(348, 206), Size = UDim2.fromOffset(672, 400), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, frame)
make("UIGridLayout", { CellSize = if small then UDim2.fromOffset(172, 168) else UDim2.fromOffset(208, 200), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, list)
make("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, list)
local empty = text(frame, { Position = UDim2.fromOffset(348, 350), Size = UDim2.fromOffset(672, 40), Text = "여기에는 아직 없어요", TextColor3 = MUTED, Visible = false })
local tiles = {}

local function build()
	for i, item in Items.List do
		local order = i + (if item.Pass and (item.Form or item.ShotForm or item.Slot == "Finisher") then -500 elseif item.Gold == 0 then 0 elseif item.Pass then 1000 elseif item.Gems then 2000 else 3000)
		local tile = make("TextButton", { LayoutOrder = order, BackgroundColor3 = CARD, Text = "", BorderSizePixel = 0, AutoButtonColor = false, Visible = false }, list)
		round(tile, 12)
		local stroke = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = LINE }, tile)
		local view = viewport(tile, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -72), BackgroundColor3 = backdrop(item.Style) })
		task.delay((i // 6) * 0.04, thumbnail, view, item)
		text(tile, { Position = UDim2.new(0, 12, 1, -60), Size = UDim2.new(1, -24, 0, 26), Text = item.Name, TextSize = 16, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd })
		local price = text(tile, { Position = UDim2.new(0, 12, 1, -34), Size = UDim2.new(1, -24, 0, 24), TextSize = 15, TextXAlignment = LEFT })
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

---------------------------------------------------------------- 1판 무료 체험 종료 후 구매 유도 팝업
local offerGui = Ui.screen("TrialOffer", 16)
local offerFrame = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, 460),
	BackgroundColor3 = INK, BackgroundTransparency = 0.02, BorderSizePixel = 0, Visible = false, Active = true,
}, offerGui)
round(offerFrame, 16)
Ui.panel(offerFrame)
make("UIStroke", { Color = GOLD, Thickness = 2 }, offerFrame)
local offerTitle = text(offerFrame, { Position = UDim2.fromOffset(24, 18), Size = UDim2.new(1, -48, 0, 34), TextSize = 23, Font = Enum.Font.GothamBlack, TextColor3 = GOLD })
local offerSub = text(offerFrame, { Position = UDim2.fromOffset(24, 54), Size = UDim2.new(1, -48, 0, 42), TextSize = 14, Font = Enum.Font.Gotham, TextColor3 = MUTED, TextWrapped = true })
local offerView = viewport(offerFrame, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 104), Size = UDim2.fromOffset(240, 166) })
local offerItem: any = nil
local offerBuy = button(offerFrame, { Position = UDim2.fromOffset(34, 286), Size = UDim2.new(1, -68, 0, 52), TextSize = 20 }, function()
	if not offerItem then
		return
	end
	offerFrame.Visible = false
	Shop.buy(offerItem)
end)
local offerStarter = button(offerFrame, {
	Position = UDim2.fromOffset(34, 346), Size = UDim2.new(1, -68, 0, 44), TextSize = 16, BackgroundColor3 = PINK, TextColor3 = Color3.new(1, 1, 1),
	Text = "🔥 99 로벅스 첫 결제 스타터 팩으로 특가 획득!",
}, function()
	offerFrame.Visible = false
	Remote:FireServer("Buy", Items.StarterPack.Id)
end)
button(offerFrame, { Position = UDim2.fromOffset(34, 398), Size = UDim2.new(1, -68, 0, 40), Text = "내일 또 체험할게요 (닫기)", TextSize = 15, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	offerFrame.Visible = false
end)

function Shop.hideOffer()
	offerFrame.Visible = false
end

function Shop.showTrialOffer(itemId: string)
	local item = Items.ById[itemId]
	if not item then
		return
	end
	refresh()
	if owns(item, mineNow) then
		return
	end
	offerItem = item
	offerTitle.Text = Ui.t("방금 써 본 [" .. item.Name .. "] 어떠셨나요?")
	offerSub.Text = Ui.t("오늘의 1판 무료 스킨 체험을 마쳤어요!\n지금 영구 소장하면 횟수 제한 없이 언제든 착용하고 싸울 수 있어요.")
	offerView.BackgroundColor3 = backdrop(item.Style)
	thumbnail(offerView, item)
	offerBuy.Text = Ui.t("지금 영구 소장하기 · " .. priceText(item))
	offerStarter.Visible = player:GetAttribute("StarterOwned") ~= true
	offerFrame.Visible = true
end

---------------------------------------------------------------- 갱신
local paintAt = 0
function Shop.open(pickedClass: string, asCloset: boolean)
	if frame.Visible and closet == asCloset then
		return
	end
	closet = asCloset
	refresh()
	title.Text = Ui.t(if closet then "내 옷장" else "상점")
	empty.Text = Ui.t(if closet then "아직 없어요. 상점이나 뽑기에서 얻을 수 있어요" else "여기에는 아직 없어요")
	charge.Visible = not closet
	for _, tab in filterTabs do
		tab.Visible = not closet and not small
	end
	if closet then
		put(list, 348, 164, 672, 442, 282, 158, 566, 310)
	else
		put(list, 348, 206, 672, 400, 282, 158, 566, 310)
	end
	put(empty, 348, 350, 672, 40, 282, 280, 566, 40)
	if #tiles == 0 then
		build()
	end
	choose(slot, if slot == "Shield" then "Warrior" else pickedClass)
	paintAt = 0
	frame.Visible = true
end
-- 라운드 사이에 연 옷장: 남은 시간을 제목 옆에 보여 줍니다
function Shop.countdown(seconds: number?)
	if closet then
		title.Text = Ui.t(if seconds then "내 옷장  " .. seconds .. "초" else "내 옷장")
	end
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
	local far = if class == "Warrior" then 14.5 else 11.5
	camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * far, 1.6, -math.cos(a) * far), Vector3.new(0, 0.4, 0))
	if os.clock() < paintAt then
		return
	end
	paintAt = os.clock() + 0.1

	refresh()
	local gold = player:GetAttribute("Gold") or 0
	local gems = player:GetAttribute("Gems") or 0
	local trialId = player:GetAttribute("TrialItem")
	local today = os.time() // 86400
	local tunaFree = (player:GetAttribute("TunaDay") or 0) < today
	local trialUsed = (player:GetAttribute("TrialDay") or 0) >= today and not (selected and selected.Id == Items.DailyTrial and tunaFree)
	starterBtn.Visible = not closet and player:GetAttribute("StarterOwned") ~= true
	purse.Text = Ui.t("골드 " .. gold .. "   보석 " .. gems)
	for id, tab in slotTabs do
		tab.BackgroundColor3 = if id == slot then GOLD else LINE
		tab.TextColor3 = if id == slot then INK else PAPER
	end
	for id, tab in classTabs do
		tab.Visible = slot ~= "Shield" and slot ~= "Finisher"
		tab.BackgroundColor3 = if id == class then PAPER else CARD
		tab.TextColor3 = if id == class then INK else PAPER
	end
	classNote.Text = Ui.t(if slot == "Shield" then "방패는 전사만 들어요" elseif slot == "Finisher" then "적을 쓰러뜨릴 때 나오는 연출이에요" elseif closet then "누르면 바로 입어요" else "외형만 바뀌고 피해량은 같아요")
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
		local trialing = trialId == item.Id
		tile.price.Text = Ui.t(if trialing then "🎁 1판 체험 중" elseif on then "장착 중" elseif owns(item, mineNow) then "보유" else (if item.Draw then Items.Rarities[item.Draw].Name .. "  " else "") .. priceText(item))
		tile.price.TextColor3 = if trialing then PINK elseif on then GREEN elseif owns(item, mineNow) then MUTED elseif item.Draw then Items.Rarities[item.Draw].Color else GOLD
		tile.stroke.Color = if item == selected then GOLD else LINE
		tile.stroke.Thickness = if item == selected then 3 else 1
	end

	action.Visible = selected ~= nil
	if closet then
		trialBtn.Visible = false
		gift.Text = Ui.t("무기만 남기고 모두 벗기")
		gift.BackgroundColor3, gift.TextColor3 = LINE, PAPER
	end
	if not selected then
		nameText.Text = Ui.t("아무것도 안 입었어요")
		note.Text = Ui.t("오른쪽에서 골라 보세요")
		paintBig()
		return
	end
	local has = owns(selected, mineNow)
	local on = wearing(selected)
	nameText.Text = Ui.t(selected.Name)
	note.Text = Ui.t(if selected.QuestReward then "솔로 모험 1장을 끝내면 무료 획득!"
		elseif selected.Pass == 0 and not has and RunService:IsStudio() then "상품 ID가 아직 없어 스튜디오 시험용으로 지급돼요"
		elseif selected.ShotForm then "날아가는 투사체 모양까지 바뀌어요! (피해량은 같음)"
		elseif selected.Effect then "공격 모션과 이펙트도 바뀌어요! (피해량은 같음)"
		elseif selected.Slot == "Finisher" then "적을 쓰러뜨리는 순간 상대 화면에도 멋지게 터져요"
		else "겉모습만 바뀌고 성능은 공정하게 같아요")
	local afford = if selected.QuestReward then false elseif selected.Gold then gold >= selected.Gold elseif selected.Gems then gems >= gemPrice(selected) else true
	action.Text = Ui.t(if on then (if selected.Slot == "Weapon" then "장착 중" else "벗기")
		elseif has then "장착하기"
		elseif selected.Gems and not afford then priceText(selected) .. " (보석 사기)"
		else priceText(selected))
	action.BackgroundColor3 = if on then GREEN elseif has then PAPER elseif afford or selected.Gems then GOLD else LINE
	action.TextColor3 = if has or afford or selected.Gems then INK else MUTED
	if closet then
		paintBig()
		return
	end
	local canTrial = not has and selected.Slot == "Weapon" and not selected.QuestReward and (selected.Pass ~= nil or selected.Gems ~= nil)
	trialBtn.Visible = canTrial
	if canTrial then
		local active = trialId == selected.Id
		trialBtn.Text = Ui.t(if active then "🎁 1판 무료 체험 적용 중 (누르면 해제)"
			elseif trialUsed then "오늘 무료 체험 완료 · 영구 소장해 보세요!"
			else "🎁 오늘 1판 무료로 써 보기 (하루 1회)")
		trialBtn.BackgroundColor3 = if active then GREEN elseif trialUsed then LINE else PINK
	end
	local given = (player:GetAttribute("GiftDay") or 0) >= os.time() // 86400
	gift.Text = Ui.t(if given then "오늘 선물을 받았어요" else "매일 무료 선물 (" .. Config.Economy.DailyGift .. "골드)")
	gift.BackgroundColor3 = if given then CARD else LINE
	gift.TextColor3 = if given then MUTED else PAPER
	paintBig()
end

return Shop
