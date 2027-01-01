-- 기술 이름, 누르는 버튼, 수치를 보여 주는 묶음. 직업 고르는 화면과 연습 중 왼쪽 안내에서 같이 씁니다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local SkillText = require(ReplicatedStorage.Shared.SkillText)
local Ui = require(script.Parent.Ui)

local SkillInfo = {}
local LEFT, TOP = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top

-- 기술 4개를 한 줄에 columns개씩 놓습니다 (dx, dy: 칸 간격, size: 이름 글씨 크기). 돌려준 함수에 직업을 넣으면 내용이 바뀝니다
function SkillInfo.new(parent: Instance, x: number, y: number, width: number, columns: number, dx: number, dy: number, size: number): (class: string) -> ()
	local rows = {}
	for i, slot in Config.Slots do
		local left, top = x + ((i - 1) % columns) * dx, y + ((i - 1) // columns) * dy
		rows[slot] = {
			name = Ui.text(parent, { Position = UDim2.fromOffset(left, top), Size = UDim2.fromOffset(width, size + 3), TextSize = size, TextXAlignment = LEFT }),
			note = Ui.text(parent, { Position = UDim2.fromOffset(left, top + size + 4), Size = UDim2.fromOffset(width, dy - size - 6), TextSize = size - 2, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(205, 200, 212), TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = TOP }),
		}
		if not Ui.touch then
			Ui.text(parent, { Position = UDim2.fromOffset(left, top), Size = UDim2.fromOffset(width, size + 3), Text = SkillText.KEYS[slot], TextSize = size - 3, TextColor3 = Ui.GOLD, TextXAlignment = Enum.TextXAlignment.Right })
		end
	end
	local shown = nil
	return function(class: string)
		if class ~= shown then
			shown = class
			for slot, row in rows do
				local info = Config.Classes[class].Slots[slot]
				row.name.Text = Ui.t(info.Name)
				row.note.Text = Ui.t(SkillText.of(info))
			end
		end
	end
end

return SkillInfo
