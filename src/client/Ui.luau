-- UI 만들기 도우미와 공통 색
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Ui = {}
Ui.INK = Color3.fromRGB(22, 20, 28)
Ui.PAPER = Color3.fromRGB(242, 236, 224)
Ui.GOLD = Color3.fromRGB(232, 184, 82)
Ui.MUTED = Color3.fromRGB(165, 158, 170)
Ui.LINE = Color3.fromRGB(70, 65, 80)
Ui.touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

function Ui.make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class)
	for key, value in props do
		(item :: any)[key] = value
	end
	item.Parent = parent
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
