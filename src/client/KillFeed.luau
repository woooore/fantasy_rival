-- 오른쪽 위 킬로그: 누가 어떤 무기로 누구를 쓰러뜨렸는지 (우리 팀은 파랑, 적은 빨강)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Items = require(ReplicatedStorage.Shared.Items)
local Shop = require(script.Parent.Shop)
local Ui = require(script.Parent.Ui)
local player = Players.LocalPlayer

local KillFeed = {}
local MAX, STAY = 5, 6
local rows = {}
local order = 0

local frame = Ui.make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 128), Size = UDim2.fromOffset(520, 200), BackgroundTransparency = 1 }, Ui.screen("KillFeed", 2))
Ui.scaled(frame)
Ui.make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right }, frame)

local BLUE, RED = Color3.fromRGB(110, 185, 255), Color3.fromRGB(255, 122, 110)
local ICON = Vector2.new(92, 32)

-- skill은 기술 이름. 몬스터처럼 무기가 없을 때만 글로 보여 줍니다
function KillFeed.add(killer, victim, skill: string)
	order += 1
	local mine = killer.id == player.UserId or victim.id == player.UserId
	local row = Ui.make("Frame", {
		LayoutOrder = order, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 36),
		BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.25, BorderSizePixel = 0,
	}, frame)
	Ui.round(row, 7)
	Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	local function word(at: number, words: string, color: Color3, size: number)
		Ui.text(row, { LayoutOrder = at, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), Text = words, TextColor3 = color, TextSize = size })
	end
	local function side(who): Color3
		return if who.team == player:GetAttribute("MatchTeam") then BLUE else RED
	end
	word(1, killer.name, side(killer), 16)
	local item = killer.weapon and Items.ById[killer.weapon]
	if item then
		Shop.icon(Shop.viewport(row, { LayoutOrder = 2, Size = UDim2.fromOffset(ICON.X, ICON.Y), BackgroundTransparency = 1 }), item, ICON.X / ICON.Y)
	else
		word(2, Ui.t(skill) .. "  ▶", Ui.PAPER, 13)
	end
	word(3, victim.name, side(victim), 16)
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
			local fade = TweenInfo.new(0.4)
			TweenService:Create(row, fade, { BackgroundTransparency = 1 }):Play()
			for _, piece in row:GetChildren() do
				if piece:IsA("TextLabel") then
					TweenService:Create(piece, fade, { TextTransparency = 1 }):Play()
				elseif piece:IsA("ViewportFrame") then
					TweenService:Create(piece, fade, { ImageTransparency = 1 }):Play()
				elseif piece:IsA("UIStroke") then
					TweenService:Create(piece, fade, { Transparency = 1 }):Play()
				end
			end
			task.wait(0.4)
			row:Destroy()
		end
	end)
end

return KillFeed
