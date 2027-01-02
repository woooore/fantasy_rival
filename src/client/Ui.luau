-- UI 만들기 도우미와 공통 색
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Lang = require(ReplicatedStorage.Shared.Lang)

local Ui = {}
Ui.t = Lang.t -- 글을 나중에 바꿀 때는 item.Text = Ui.t("한국어")로 씁니다 (처음 만들 때는 저절로 번역돼요)
Ui.INK = Color3.fromRGB(22, 20, 28)
Ui.PAPER = Color3.fromRGB(242, 236, 224)
Ui.GOLD = Color3.fromRGB(232, 184, 82)
Ui.MUTED = Color3.fromRGB(165, 158, 170)
Ui.LINE = Color3.fromRGB(70, 65, 80)
Ui.touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- 번역한 글은 한국어보다 길 때가 많아서, 칸에 안 들어가면 글씨를 줄이거나 두 줄로 나눕니다 (한국어로 볼 때는 아무것도 안 합니다)
local wanted: { [Instance]: { size: number, wrap: boolean } } = {}
setmetatable(wanted :: any, { __mode = "k" })
local FAR = Vector2.new(100000, 100000)

-- UIScale로 키우기 전의 크기
local function box(item: Instance): Vector2
	if item:IsA("GuiObject") then
		local grid = item.Parent and item.Parent:FindFirstChildOfClass("UIGridLayout")
		local size = if grid then grid.CellSize else item.Size
		if size.X.Scale == 0 and size.Y.Scale == 0 then
			return Vector2.new(size.X.Offset, size.Y.Offset)
		end
		local outer = if item.Parent then box(item.Parent) else Vector2.zero
		return Vector2.new(size.X.Scale * outer.X + size.X.Offset, size.Y.Scale * outer.Y + size.Y.Offset)
	elseif item:IsA("BillboardGui") then
		return Vector2.new(item.Size.X.Offset, item.Size.Y.Offset)
	elseif item:IsA("SurfaceGui") then
		local part = item.Adornee or item.Parent
		return if part and part:IsA("BasePart") then Vector2.new(part.Size.X, part.Size.Y) * item.PixelsPerStud else item.AbsoluteSize
	end
	return Workspace.CurrentCamera.ViewportSize
end

local function fits(item: any, size: number, wrap: boolean, room: Vector2): boolean
	if wrap then
		for word in item.Text:gmatch("%S+") do -- 낱말 가운데가 끊기지 않게
			if TextService:GetTextSize(word, size, item.Font, FAR).X > room.X then
				return false
			end
		end
	end
	local need = TextService:GetTextSize(item.Text, size, item.Font, if wrap then Vector2.new(room.X, 100000) else FAR)
	return need.X <= room.X and need.Y <= math.max(room.Y, size)
end

local function fit(item: any)
	local want = wanted[item]
	if not want or item.Text == "" then
		return
	end
	local room = box(item) - Vector2.new(if item:IsA("TextButton") then 10 else 0, 0)
	if room.X <= 0 then
		return
	end
	local size, wrap = want.size, want.wrap
	while not fits(item, size, wrap, room) do
		if not wrap and size <= want.size * 0.72 then
			size, wrap = math.floor(want.size * 0.85), true -- 많이 줄여도 안 들어가면 두 줄로
		elseif size <= math.max(8, want.size * 0.4) then
			break
		else
			size -= 1
		end
	end
	item.TextSize, item.TextWrapped = size, wrap
end

function Ui.fit(item: any)
	if not Lang.on or wanted[item] or item.TextScaled or item.RichText or item.AutomaticSize ~= Enum.AutomaticSize.None or item.TextTruncate ~= Enum.TextTruncate.None then
		return
	end
	wanted[item] = { size = item.TextSize, wrap = item.TextWrapped }
	local function again()
		fit(item)
	end
	item:GetPropertyChangedSignal("Text"):Connect(again)
	item:GetPropertyChangedSignal("Size"):Connect(again)
	fit(item)
end

-- 글씨 크기를 나중에 바꿀 때
function Ui.size(item: any, size: number)
	local want = wanted[item]
	if not want then
		item.TextSize = size
	elseif want.size ~= size then
		want.size = size
		fit(item)
	end
end

function Ui.make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class)
	for key, value in props do
		(item :: any)[key] = if key == "Text" then Lang.t(value) else value
	end
	item.Parent = parent
	if class == "TextLabel" or class == "TextButton" then
		Ui.fit(item)
	end
	return item
end

function Ui.round(parent: Instance, px: number)
	Ui.make("UICorner", { CornerRadius = UDim.new(0, px) }, parent)
end

function Ui.text(parent: Instance, props: { [string]: any }): TextLabel
	local base: { [string]: any } = {
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextColor3 = Ui.PAPER, TextSize = 18, Text = "",
	}
	for key, value in props do
		base[key] = value
	end
	return Ui.make("TextLabel", base, parent)
end

function Ui.button(parent: Instance, props: { [string]: any }, onClick: () -> ()): TextButton
	local base: { [string]: any } = {
		BackgroundColor3 = Ui.GOLD, TextColor3 = Ui.INK, Font = Enum.Font.GothamBlack, TextSize = 20, BorderSizePixel = 0,
	}
	for key, value in props do
		base[key] = value
	end
	local button = Ui.make("TextButton", base, parent)
	Ui.round(button, 10)
	button.Activated:Connect(onClick)
	return button
end

-- 단추 위쪽에 걸치는 딱지
function Ui.badge(button: GuiObject, words: string): TextLabel
	local badge = Ui.text(button, {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -9), Size = UDim2.fromOffset(84, 20), Text = words, TextSize = 13,
		BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(240, 88, 165), TextColor3 = Color3.new(1, 1, 1),
	})
	Ui.round(badge, 7)
	return badge
end
-- 아직 공개 전인 직업의 단추. 남은 시간을 보여 주다가, 시각이 되면 딱지를 떼고 onOpen을 부릅니다
function Ui.soon(button: GuiObject, class: string, onOpen: (() -> ())?)
	local badge = Ui.badge(button, "공개 예정")
	badge.Size = UDim2.fromOffset(104, 20)
	task.spawn(function()
		while Config.isSoon(class) do
			local left = Config.opensIn(class)
			badge.Text = Ui.t(if left >= 3600 then math.floor(left / 3600) .. "시간 뒤 공개" elseif left >= 60 then math.floor(left / 60) .. "분 뒤 공개" else "곧 공개!")
			task.wait(math.min(5, left + 0.1))
		end
		badge.Text = Ui.t("새로 나옴!")
		badge.Visible = Workspace:GetServerTimeNow() < Config.Classes[class].OpensAt + 14 * 86400 -- 두 주 동안만 새로 나온 표시를 합니다
		if onOpen then
			onOpen()
		end
	end)
end

-- 화면 크기에 맞춰 묶음별로 키우거나 줄입니다. 휴대폰은 글씨가 너무 작아지지 않게 덜 줄입니다
local SMALLEST = if Ui.touch then 0.65 else 0.5
local scales: { [UIScale]: GuiObject | boolean } = {}
local function factor(panel: GuiObject | boolean): number
	local size = Workspace.CurrentCamera.ViewportSize
	local base = math.clamp(math.min(size.X / 1280, size.Y / 720), SMALLEST, 1.4)
	if typeof(panel) ~= "Instance" then
		return base
	end
	-- 가운데에 여는 창은 화면에 꽉 차는 크기까지 키웁니다 (큰 화면에서는 원래 크기만큼만)
	local box = (panel :: GuiObject).Size
	return math.max(0.3, math.min(size.X * 0.97 / box.X.Offset, size.Y * 0.95 / box.Y.Offset, math.max(1, base)))
end
local function track(item: GuiObject, panel: GuiObject | boolean)
	scales[Ui.make("UIScale", { Scale = factor(panel) }, item)] = panel
end
function Ui.scaled(item: GuiObject)
	track(item, false)
end
-- 크기를 픽셀(Offset)로 정한 창에만 씁니다
function Ui.panel(item: GuiObject)
	track(item, item)
end
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	for scale, panel in scales do
		scale.Scale = factor(panel)
	end
end)

function Ui.screen(name: string, order: number): ScreenGui
	return Ui.make("ScreenGui", { Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = order },
		Players.LocalPlayer:WaitForChild("PlayerGui"))
end

return Ui
