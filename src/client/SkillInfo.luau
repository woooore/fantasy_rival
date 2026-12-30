-- 기술 이름, 누르는 버튼, 수치를 보여 주는 묶음. 직업 카드, 연습 화면, 연습 중 왼쪽 안내에서 같이 씁니다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local SkillText = require(ReplicatedStorage.Shared.SkillText)
local Ui = require(script.Parent.Ui)

local SkillInfo = {}
local LEFT, TOP = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top

-- 기술 4개를 dx, dy만큼씩 옮겨 가며 놓습니다. 돌려준 함수에 직업을 넣으면 내용이 바뀝니다
function SkillInfo.new(parent: Instance, x: number, y: number, width: number, dx: number, dy: number): (class: string) -> ()
	local rows = {}
	for i, slot in Config.Slots do
		local left, top = x + (i - 1) * dx, y + (i - 1) * dy
		rows[slot] = {
			name = Ui.text(parent, { Position = UDim2.fromOffset(left, top), Size = UDim2.fromOffset(width, 18), TextSize = 15, TextXAlignment = LEFT }),
			note = Ui.text(parent, { Position = UDim2.fromOffset(left, top + 19), Size = UDim2.fromOffset(width, 48), TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(205, 200, 212), TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = TOP }),
		}
		if not Ui.touch then
			Ui.text(parent, { Position = UDim2.fromOffset(left, top), Size = UDim2.fromOffset(width, 18), Text = SkillText.KEYS[slot], TextSize = 12, TextColor3 = Ui.GOLD, TextXAlignment = Enum.TextXAlignment.Right })
		end
	end
	local shown = nil
	return function(class: string)
		if class ~= shown then
			shown = class
			for slot, row in rows do
				local info = Config.Classes[class].Slots[slot]
				row.name.Text = info.Name
				row.note.Text = SkillText.of(info)
			end
		end
	end
end

return SkillInfo
