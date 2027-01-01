-- 모험 중 왼쪽 위의 퀘스트 안내와, 다음에 갈 곳을 가리키는 표시
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local AdventureConfig = require(ReplicatedStorage.Shared.AdventureConfig)
local QuestPath = require(script.Parent.QuestPath)
local Ui = require(script.Parent.Ui)
local LEFT, TOP = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top

local QuestHud = {}

local frame = Ui.make("Frame", {
	Position = UDim2.fromOffset(20, 70), Size = UDim2.fromOffset(330, 0), AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.25, BorderSizePixel = 0, Visible = false,
}, Ui.screen("Quest", 2))
Ui.round(frame, 12)
Ui.scaled(frame)
Ui.make("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, frame)
Ui.make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, frame)
local job = Ui.text(frame, { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 18), TextSize = 14, TextColor3 = Ui.MUTED, TextXAlignment = LEFT })
local title = Ui.text(frame, { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 24), TextSize = 20, Font = Enum.Font.GothamBlack, TextColor3 = Ui.GOLD, TextXAlignment = LEFT })
local goals = Ui.text(frame, { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 16, Font = Enum.Font.GothamMedium, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = TOP })
local way = Ui.make("Frame", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1 }, frame)
local arrow = Ui.text(way, { Size = UDim2.fromOffset(24, 24), Text = "▲", TextSize = 18, TextColor3 = Ui.GOLD })
local place = Ui.text(way, { Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -32, 1, 0), TextSize = 15, TextXAlignment = LEFT })

-- 갈 곳 위에 떠 있는 표시
local anchor = Ui.make("Attachment", { Name = "QuestGuide" }, Workspace.Terrain)
local board = Ui.make("BillboardGui", { Adornee = anchor, Size = UDim2.fromOffset(220, 60), AlwaysOnTop = true, LightInfluence = 0, Enabled = false, ResetOnSpawn = false }, Players.LocalPlayer:WaitForChild("PlayerGui"))
local mark = Ui.text(board, { Size = UDim2.fromScale(1, 1), TextSize = 16, TextColor3 = Ui.GOLD, TextStrokeTransparency = 0.3 })

function QuestHud.update(state: Instance?, root: BasePart?)
	local phase = state and state:GetAttribute("Phase")
	local on = state ~= nil and state:GetAttribute("Mode") == "Adventure" and phase == "Fight"
	frame.Visible = on
	local target = if on and state then state:GetAttribute("Guide") else nil
	board.Enabled = false
	QuestPath.update(target, root)
	if not on or not state then
		return
	end
	job.Text = Ui.t((state:GetAttribute("Job") or "") .. "  Lv." .. (state:GetAttribute("Level") or 1) .. (if (state:GetAttribute("Level") or 1) >= AdventureConfig.MaxLevel then "  (다음 레벨 준비 중)" else ""))
	title.Text = Ui.t(state:GetAttribute("QuestTitle") or "")
	goals.Text = Ui.t(state:GetAttribute("QuestText") or "")
	way.Visible = target ~= nil and root ~= nil
	if not target or not root then
		return
	end
	local offset = target - root.Position
	local distance = math.floor(offset.Magnitude)
	place.Text = Ui.t((state:GetAttribute("GuideName") or "") .. "  " .. distance .. "m")
	-- 보는 방향을 기준으로 화살표를 돌립니다
	local look = Workspace.CurrentCamera.CFrame.LookVector
	arrow.Rotation = math.deg(math.atan2(-look.Z, look.X) - math.atan2(-offset.Z, offset.X))
	anchor.Position = target + Vector3.new(0, 9, 0)
	board.Enabled = distance > 16
	mark.Text = Ui.t((state:GetAttribute("GuideName") or "") .. "  " .. distance .. "m\n▼")
end

return QuestHud
