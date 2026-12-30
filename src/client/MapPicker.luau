-- 맵 고르기 줄. 플레이어와 대전, 혼자 연습 화면이 같은 선택을 나눠 씁니다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)
local Remote = ReplicatedStorage.Remotes.Lobby

local MapPicker = {}
local chosen = "Random"
local cards = {}

local function paint()
	for _, card in cards do
		card.stroke.Color = if card.id == chosen then Ui.GOLD else Ui.LINE
		card.stroke.Thickness = if card.id == chosen then 3 else 1
	end
end

function MapPicker.new(parent: Instance, y: number, width: number, height: number, x: number)
	local row = Ui.make("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height), BackgroundTransparency = 1 }, parent)
	local list = { "Random", table.unpack(Config.MapOrder) }
	local gap = 10
	local each = (width - gap * (#list - 1)) / #list
	for i, id in list do
		local info = Config.Maps[id]
		local color = if info then info.Color else Color3.fromRGB(90, 84, 104)
		local button = Ui.button(row, {
			Position = UDim2.fromOffset((i - 1) * (each + gap), 0), Size = UDim2.fromOffset(each, height),
			Text = if info then info.Name else "무작위", TextSize = 16, TextWrapped = true,
			BackgroundColor3 = color, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.5,
		}, function()
			chosen = id
			Remote:FireServer("Map", id)
			paint()
		end)
		local stroke = Ui.make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
		table.insert(cards, { id = id, stroke = stroke })
	end
	paint()
	return row
end

function MapPicker.get(): string
	return chosen
end

return MapPicker
