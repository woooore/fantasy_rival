-- 움직이는 과녁의 위치. 서버(판정)와 화면(부드러운 움직임)이 같은 계산을 씁니다
local Target = {}
Target.TAG = "SlidingTarget"

function Target.place(model: Model, t: number)
	local home, slide, period = model:GetAttribute("Home"), model:GetAttribute("Slide"), model:GetAttribute("Period")
	if home and slide and period then
		model:PivotTo(home * CFrame.new(math.sin(t / period * math.pi * 2) * slide, 0, 0))
	end
end

return Target
