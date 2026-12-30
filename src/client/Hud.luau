-- 전투 화면: 체력, 기술 대기시간, 점수판, 조준점
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local SkillText = require(ReplicatedStorage.Shared.SkillText)
local SkillInfo = require(script.Parent.SkillInfo)
local Ui = require(script.Parent.Ui)
local player = Players.LocalPlayer

local Hud = {}
Hud.onSlot = nil :: ((slot: string, down: boolean) -> ())?

local make, round, text, scaled, touch = Ui.make, Ui.round, Ui.text, Ui.scaled, Ui.touch
local INK, PAPER, GOLD, MUTED = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED
local gui = Ui.screen("ArenaHud", 1)

---------------------------------------------------------------- 점수판
local top = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(620, 58),
	BackgroundColor3 = INK, BackgroundTransparency = 0.25, BorderSizePixel = 0,
}, gui)
round(top, 10)
scaled(top)
local leftName = text(top, { Position = UDim2.fromOffset(18, 6), Size = UDim2.fromOffset(225, 26), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
local rightName = text(top, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 6), Size = UDim2.fromOffset(225, 26), TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd })
local clock = text(top, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(100, 34), TextSize = 28, Font = Enum.Font.GothamBlack })
local roundText = text(top, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(100, 16), TextSize = 13, TextColor3 = MUTED })
local pips = { {}, {} }
for side = 1, 2 do
	for i = 1, Config.Match.WinsNeeded do
		local x = 18 + (i - 1) * 30
		local pip = make("Frame", {
			AnchorPoint = Vector2.new(if side == 1 then 0 else 1, 1),
			Position = if side == 1 then UDim2.new(0, x, 1, -10) else UDim2.new(1, -x, 1, -10),
			Size = UDim2.fromOffset(24, 7), BackgroundColor3 = Color3.fromRGB(70, 65, 80), BorderSizePixel = 0,
		}, top)
		round(pip, 3)
		pips[side][i] = pip
	end
end

local banner = text(gui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.24), Size = UDim2.fromOffset(900, 70),
	Font = Enum.Font.GothamBlack, TextSize = 38, TextStrokeTransparency = 0.4,
})
scaled(banner)

---------------------------------------------------------------- 전투 화면
local combat = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, gui)
local bottom = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(520, 220), BackgroundTransparency = 1 }, combat)
scaled(bottom)
local corner = make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(290, 380), BackgroundTransparency = 1 }, combat)
scaled(corner)

local function bar(y: number, height: number, color: Color3)
	local back = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, y), Size = UDim2.fromOffset(420, height),
		BackgroundColor3 = INK, BackgroundTransparency = 0.25, BorderSizePixel = 0,
	}, bottom)
	round(back, 5)
	local fill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0 }, back)
	round(fill, 5)
	return back, fill
end
local _, healthFill = bar(-112, 24, Color3.fromRGB(94, 196, 110))
local healthText = text(healthFill.Parent, { Size = UDim2.fromScale(1, 1), TextSize = 16, ZIndex = 2, TextStrokeTransparency = 0.6 })
local guardBack, guardFill = bar(-142, 9, Color3.fromRGB(110, 165, 245))
local status = text(bottom, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -160), Size = UDim2.fromOffset(400, 26), TextSize = 20, TextStrokeTransparency = 0.4 })

local KEYS = SkillText.KEYS
local slots = {}
for i, name in Config.Slots do
	local button = make("TextButton", {
		AnchorPoint = if touch then Vector2.new(1, 1) else Vector2.new(0.5, 1),
		Position = if touch
			then UDim2.new(1, -30 - ((i - 1) % 2) * 124, 1, -190 - math.floor((i - 1) / 2) * 92)
			else UDim2.new(0.5, (i - 2.5) * 124, 1, -20),
		Size = UDim2.fromOffset(114, 78), BackgroundColor3 = INK, BackgroundTransparency = 0.25,
		Text = "", AutoButtonColor = false, ClipsDescendants = true, BorderSizePixel = 0,
	}, if touch then corner else bottom)
	round(button, 9)
	local cover = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.4, BorderSizePixel = 0 }, button)
	local key = text(button, { Position = UDim2.fromOffset(0, 7), Size = UDim2.new(1, 0, 0, 16), Text = if touch then "" else KEYS[name], TextSize = 13, TextColor3 = MUTED, ZIndex = 3 })
	local label = text(button, { Position = UDim2.fromOffset(4, 26), Size = UDim2.new(1, -8, 0, 40), TextSize = 17, TextWrapped = true, ZIndex = 3 })
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and Hud.onSlot then
			Hud.onSlot(name, true)
		end
	end)
	button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and Hud.onSlot then
			Hud.onSlot(name, false)
		end
	end)
	slots[name] = { cover = cover, label = label, key = key }
end

-- 연습할 때만 왼쪽에 나오는 기술 설명 (휴대폰은 화면이 좁아 고르는 화면에서만 보여 줍니다)
local guide = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 20, 1, -20), Size = UDim2.fromOffset(224, 334), BackgroundColor3 = INK, BackgroundTransparency = 0.3, BorderSizePixel = 0, Visible = false }, combat)
round(guide, 10)
scaled(guide)
local guideTitle = text(guide, { Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(196, 24), TextSize = 18, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left })
local describe = SkillInfo.new(guide, 14, 42, 196, 0, 72)

-- 조준점
local cross = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(60, 60), BackgroundTransparency = 1 }, combat)
local dot = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(5, 5), BackgroundColor3 = PAPER, BorderSizePixel = 0 }, cross)
round(dot, 3)
local ring = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, cross)
round(ring, 60)
local ringStroke = make("UIStroke", { Thickness = 2, Color = PAPER }, ring)
local marker = text(cross, { Size = UDim2.fromScale(1, 1), Text = "×", TextSize = 38, TextTransparency = 1 })
local hurt = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(200, 30, 30), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0 }, gui)

function Hud.hit(mine: boolean, kind: string)
	if mine then
		if kind ~= "Block" then
			hurt.BackgroundTransparency = 0.72
		end
	else
		marker.TextTransparency = 0
		marker.TextColor3 = if kind == "Head" then GOLD elseif kind == "Block" then Color3.fromRGB(140, 180, 255) else PAPER
	end
end

---------------------------------------------------------------- 머리 위 이름과 체력 (적은 빨강, 우리 팀은 파랑)
local plates = {}
local ALLY, ENEMY = Color3.fromRGB(110, 185, 255), Color3.fromRGB(226, 84, 74)
local function plate(model: Model)
	local head = model:FindFirstChild("Head")
	if plates[model] or not head then
		return
	end
	local board = make("BillboardGui", { Adornee = head, Size = UDim2.fromOffset(150, 34), StudsOffsetWorldSpace = Vector3.new(0, 2, 0), MaxDistance = 200, ResetOnSpawn = false }, player.PlayerGui)
	local label = text(board, { Size = UDim2.new(1, 0, 0, 18), TextSize = 15, TextStrokeTransparency = 0.4 })
	local back = make("Frame", { Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = INK, BorderSizePixel = 0 }, board)
	round(back, 4)
	local fill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(226, 84, 74), BorderSizePixel = 0 }, back)
	round(fill, 4)
	plates[model] = { board = board, fill = fill, label = label }
end

---------------------------------------------------------------- 매 프레임 갱신
function Hud.update(dt: number, state: Instance?, character: Model?, hum: Humanoid?)
	local t = Workspace:GetServerTimeNow()
	local phase = if state then state:GetAttribute("Phase") or "Loading" else "Lobby"
	local left = if state then math.max(0, (state:GetAttribute("EndsAt") or 0) - t) else 0
	top.Visible = state ~= nil and phase ~= "Loading"
	local message = ""
	if state and top.Visible then
		local mine = player:GetAttribute("MatchTeam")
		local practice = state:GetAttribute("Mode") == "Practice" -- 연습은 라운드와 시간제한이 없습니다
		local targets = state:GetAttribute("Foe") == "Target"
		for side, label in { leftName, rightName } do
			local name = state:GetAttribute("N" .. side) or ""
			if practice then
				name = if targets then (if side == 1 then "과녁 연습" else "") elseif side == 1 then "쓰러뜨린 봇  " .. (state:GetAttribute("Kills") or 0) else "내가 쓰러짐  " .. (state:GetAttribute("Deaths") or 0)
			elseif (state:GetAttribute("Size") or 1) > 1 then
				if side == mine then
					name = "우리: " .. name
				end
				if phase == "Fight" then
					name ..= "  " .. (state:GetAttribute("A" .. side) or 0) .. "명"
				end
			end
			label.Text = name
			label.TextColor3 = if side == mine then GOLD else PAPER
		end
		clock.Text = if practice then "연습" elseif left > 0 then tostring(math.ceil(left)) else "–"
		roundText.Text = if practice then (if touch then "" else "M: 바꾸기") else (state:GetAttribute("Round") or 1) .. "라운드"
		for side = 1, 2 do
			for i, pip in pips[side] do
				pip.Visible = not practice
				pip.BackgroundColor3 = if i <= (state:GetAttribute("S" .. side) or 0) then GOLD else Ui.LINE
			end
		end
		message = state:GetAttribute("Message") or ""
		if phase == "Countdown" then
			message = tostring(math.max(1, math.ceil(left)))
		elseif phase == "MatchEnd" then
			local gold = state:GetAttribute("Gold" .. player.UserId) or 0
			if gold > 0 then
				message ..= "  +" .. gold .. "골드"
			end
		end
	end
	banner.Text = message
	banner.TextSize = if phase == "Countdown" then 70 elseif phase == "Pick" then 28 else 38
	banner.Position = UDim2.fromScale(0.5, if phase == "Pick" then 0.17 else 0.24)

	hurt.BackgroundTransparency = math.min(1, hurt.BackgroundTransparency + dt * 1.4)
	marker.TextTransparency = math.min(1, marker.TextTransparency + dt * 4)

	for _, child in Workspace:GetChildren() do
		if child:IsA("Model") and child ~= character and child:GetAttribute("Class") then
			plate(child)
		end
	end
	for model, item in plates do
		local other = model:FindFirstChildOfClass("Humanoid")
		if not model.Parent or not other then
			item.board:Destroy()
			plates[model] = nil
		else
			local ally = model:GetAttribute("Team") == player:GetAttribute("MatchTeam")
			local class = Config.Classes[model:GetAttribute("Class")]
			-- 적이 투명이거나 쓰러지면 이름표도 숨김
			item.board.Enabled = other.Health > 0 and (ally or (model:GetAttribute("InvisibleUntil") or 0) <= t or (model:GetAttribute("SeenUntil") or 0) > t)
			item.board.AlwaysOnTop = ally
			item.label.Text = (if ally then "우리 팀  " else "") .. class.Name .. "  " .. (model:GetAttribute("Label") or "")
			item.label.TextColor3 = if ally then ALLY else PAPER
			item.fill.BackgroundColor3 = if ally then ALLY else ENEMY
			item.fill.Size = UDim2.fromScale(math.clamp(other.Health / math.max(1, other.MaxHealth), 0, 1), 1)
		end
	end

	local class = character and Config.Classes[character:GetAttribute("Class") or ""]
	combat.Visible = class ~= nil and hum ~= nil and hum.Health > 0
	if not character or not class or not hum then
		return 0
	end
	guide.Visible = not touch and state ~= nil and state:GetAttribute("Mode") == "Practice"
	if guide.Visible then
		guideTitle.Text = class.Name .. "  체력 " .. class.Health
		describe(character:GetAttribute("Class"))
	end
	healthFill.Size = UDim2.fromScale(math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1), 1)
	healthText.Text = math.ceil(hum.Health) .. " / " .. math.ceil(hum.MaxHealth)
	local maxGuard = character:GetAttribute("MaxGuard")
	local broken = (character:GetAttribute("GuardBrokenUntil") or 0) > t
	guardBack.Visible = maxGuard ~= nil
	if maxGuard then
		guardFill.Size = UDim2.fromScale((character:GetAttribute("Guard") or 0) / maxGuard, 1)
	end
	status.Text = if (character:GetAttribute("StunUntil") or 0) > t then "기절!"
		elseif broken then "방패가 깨졌어요"
		elseif (character:GetAttribute("InvisibleUntil") or 0) > t then "투명 상태 (맞으면 피해를 입어요)"
		elseif (character:GetAttribute("ClimbUntil") or 0) > t then string.format("질주 %.1f초 (벽 쪽으로 달리면 올라가요)", character:GetAttribute("ClimbUntil") - t)
		elseif (character:GetAttribute("SlowUntil") or 0) > t then "느려짐"
		else ""

	for name, slot in slots do
		local info = class.Slots[name]
		local remain = (character:GetAttribute("CD_" .. name) or 0) - t
		local long = info.Cooldown and info.Cooldown > 2
		slot.label.Text = if long and remain > info.Cooldown + 0.05 then "사용 중" elseif long and remain > 0 then string.format("%.1f", remain) else info.Name
		slot.cover.Size = UDim2.fromScale(1, if (long or info.Kind == "Throw") and remain > 0 then math.clamp(remain / info.Cooldown, 0, 1) else 0)
	end

	local power = 0
	local draw = character:GetAttribute("DrawStart")
	if draw then
		power = math.clamp((t - draw) / class.Slots.Primary.DrawTime, 0, 1)
	end
	ring.Visible = draw ~= nil
	ring.Size = UDim2.fromScale(1.1 - power * 0.7, 1.1 - power * 0.7)
	ringStroke.Color = if power >= 1 then GOLD else PAPER
	return power
end

return Hud
