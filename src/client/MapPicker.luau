-- 맵 고르기 줄. 화면마다 독립된 선택 상태를 가질 수도 있고, 서버에 선호 맵을 보낼 수도 있습니다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)
local Remote = ReplicatedStorage.Remotes.Lobby

local MapPicker = {}

function MapPicker.new(parent: Instance, y: number, width: number, height: number, x: number, syncServer: boolean?)
	local chosen = "Random"
	local cards = {}
	local function paint()
		for _, card in cards do
			card.stroke.Color = if card.id == chosen then Ui.GOLD else Ui.LINE
			card.stroke.Thickness = if card.id == chosen then 3 else 1
		end
	end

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
			if syncServer then
				Remote:FireServer("Map", id)
			end
			paint()
		end)
		local stroke = Ui.make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
		table.insert(cards, { id = id, stroke = stroke })
	end
	paint()
	return {
		row = row,
		get = function(): string
			return chosen
		end,
		set = function(id: string)
			chosen = id
			paint()
		end,
	}
end

return MapPicker
