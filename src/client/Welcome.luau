-- 날마다 처음 들어왔을 때 뜨는 카드: 오늘의 참치 체험을 알리고 바로 봇전으로 데려갑니다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage.Shared.Items)
local Shop = require(script.Parent.Shop)
local Ui = require(script.Parent.Ui)
local player = Players.LocalPlayer

local Welcome = {}
Welcome.onFight = function() end

local item = Items.ById[Items.DailyTrial]
local frame = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(460, 392), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true }, Ui.screen("Welcome", 15))
Ui.round(frame, 16)
Ui.panel(frame)
Ui.make("UIStroke", { Color = Ui.GOLD, Thickness = 2 }, frame)
Ui.text(frame, { Position = UDim2.fromOffset(24, 18), Size = UDim2.fromOffset(412, 36), Text = "오늘의 무료 체험!", TextSize = 26, Font = Enum.Font.GothamBlack, TextColor3 = Ui.GOLD })
local view = Shop.viewport(frame, { Position = UDim2.fromOffset(60, 64), Size = UDim2.fromOffset(340, 150) })
Ui.text(frame, { Position = UDim2.fromOffset(24, 224), Size = UDim2.fromOffset(412, 28), Text = item.Name, TextSize = 22, Font = Enum.Font.GothamBlack })
Ui.text(frame, { Position = UDim2.fromOffset(24, 254), Size = UDim2.fromOffset(412, 44), Text = "전사로 한 판 싸우는 동안 쓸 수 있어요.\n날마다 한 번씩 드려요", TextSize = 16, TextWrapped = true, TextColor3 = Ui.MUTED })

local seenAt: number? = nil
local done = false
Ui.button(frame, { Position = UDim2.fromOffset(24, 316), Size = UDim2.fromOffset(264, 54), Text = "봇과 싸워 보기", TextSize = 20 }, function()
	done = true
	Welcome.onFight()
end)
Ui.button(frame, { Position = UDim2.fromOffset(300, 316), Size = UDim2.fromOffset(136, 54), Text = "나중에", TextSize = 18, BackgroundColor3 = Ui.LINE, TextColor3 = Ui.PAPER }, function()
	done = true
end)

-- idle: 대기실에서 아무 창도 열지 않은 상태. 한 번 접속에 한 번만 띄웁니다
function Welcome.update(idle: boolean)
	local offered = player:GetAttribute("TrialItem") == item.Id and (player:GetAttribute("TunaDay") or 0) < os.time() // 86400
	if done or not idle or not offered then
		done = done or frame.Visible
		frame.Visible = false
		return
	end
	seenAt = seenAt or os.clock()
	if not frame.Visible and os.clock() - (seenAt :: number) > 1.5 then
		Shop.icon(view, item, 340 / 150)
		frame.Visible = true
	end
end

return Welcome
