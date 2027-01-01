-- 오른쪽 위 킬로그: 누가 무엇으로 누구를 쓰러뜨렸는지 (우리 팀은 파랑, 적은 빨강)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Ui = require(script.Parent.Ui)
local player = Players.LocalPlayer

local KillFeed = {}
local MAX, STAY = 5, 6
local rows = {}
local order = 0

local frame = Ui.make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 116), Size = UDim2.fromOffset(520, 200), BackgroundTransparency = 1 }, Ui.screen("KillFeed", 2))
Ui.scaled(frame)
Ui.make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right }, frame)

local function name(who): string
	local color = if who.team == player:GetAttribute("MatchTeam") then "#6EB9FF" else "#FF7A6E"
	local safe = who.name:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
	return '<font color="' .. color .. '">' .. safe .. "</font>"
end

function KillFeed.add(killer, victim, weapon: string)
	order += 1
	local mine = killer.id == player.UserId or victim.id == player.UserId
	local row = Ui.text(frame, {
		LayoutOrder = order, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 32), TextSize = 16, RichText = true,
		BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.25, BorderSizePixel = 0,
		Text = name(killer) .. '  <font size="13">' .. Ui.t(weapon) .. "  ▶</font>  " .. name(victim),
	})
	Ui.round(row, 7)
	Ui.make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, row)
	if mine then
		-- 내가 쓰러뜨렸거나 쓰러진 줄은 테두리로 표시합니다
		Ui.make("UIStroke", { Color = Ui.GOLD, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, row)
	end
	table.insert(rows, row)
	if #rows > MAX then
		table.remove(rows, 1):Destroy()
	end
	task.delay(STAY, function()
		local i = table.find(rows, row)
		if i then
			table.remove(rows, i)
			TweenService:Create(row, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
			task.wait(0.4)
			row:Destroy()
		end
	end)
end

return KillFeed
