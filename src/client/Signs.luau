-- 서버가 월드에 만든 글씨(간판, 이름표, E키 안내)를 내 언어로 바꿉니다. 한국어로 볼 때는 아무것도 안 합니다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lang = require(ReplicatedStorage.Shared.Lang)
local Ui = require(script.Parent.Ui)

local function follow(item: any, property: string)
	local function change()
		local text = Lang.t(item[property])
		if text ~= item[property] then
			item[property] = text
		end
	end
	item:GetPropertyChangedSignal(property):Connect(change)
	change()
end

local function look(item: Instance)
	if item:IsA("TextLabel") then
		follow(item, "Text")
		Ui.fit(item)
	elseif item:IsA("ProximityPrompt") then
		follow(item, "ActionText")
		follow(item, "ObjectText")
	end
end

if Lang.on then
	Workspace.DescendantAdded:Connect(look)
	for _, item in Workspace:GetDescendants() do
		look(item)
	end
end

return {}
