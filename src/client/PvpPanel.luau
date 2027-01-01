-- 플레이어와의 대결 화면: 인원 고르기, 파티 초대와 편 나누기(따로 여는 화면), 받은 초대
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)
local Remote = ReplicatedStorage.Remotes.Lobby
local player = Players.LocalPlayer

local make, round, text, button = Ui.make, Ui.round, Ui.text, Ui.button
local INK, PAPER, GOLD, MUTED, LINE = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED, Ui.LINE
local CARD = Color3.fromRGB(38, 35, 47)
local LEFT = Enum.TextXAlignment.Left

local Pvp = {}
Pvp.toast = nil :: ((message: string) -> ())?
Pvp.onClose = nil :: (() -> ())?
local RED, BLUE = Color3.fromRGB(196, 62, 66), Color3.fromRGB(58, 104, 206)
local size: any = 1 -- 1~5 또는 "FFA"(개인전)

local gui = Ui.screen("Pvp", 6)
local frame = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(720, 424), BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true }, gui)
round(frame, 16)
Ui.panel(frame)
local title = text(frame, { Position = UDim2.fromOffset(28, 18), Size = UDim2.fromOffset(500, 40), TextSize = 29, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = LEFT })
button(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 18), Size = UDim2.fromOffset(112, 42), Text = "닫기", TextSize = 18, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	if Pvp.onClose then
		Pvp.onClose()
	end
end)
-- 휴대폰에서도 크게 보이게 인원 고르기, 파티, 편 나누기를 따로 보여 줍니다
local view = "Play" -- "Play", "Party", "Versus"
local atLeast = 1 -- 편 나누기에서 한 편의 최소 인원 (모자라면 봇)
local function page(): Frame
	return make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, frame)
end
local play, party, versus = page(), page(), page()

---------------------------------------------------------------- 인원
local sizes: { [any]: TextButton } = {}
for i, count in { 1, 2, 3, 4, 5, "FFA" } do
	local free = count == "FFA"
	sizes[count] = button(play, { Position = UDim2.fromOffset(28 + ((i - 1) % 3) * 226, 74 + ((i - 1) // 3) * 94), Size = UDim2.fromOffset(212, 84), RichText = true, TextSize = 26,
		Text = if free then "개인전\n<font size=\"16\">" .. Config.FreeForAll.Players .. "명이 모두 서로 적</font>"
			else count .. " 대 " .. count .. "\n<font size=\"16\">" .. (if count == 1 then "혼자서 겨루기" else count .. "명이 한 팀") .. "</font>" }, function()
		size = count
	end)
end
local hint = text(play, { Position = UDim2.fromOffset(28, 264), Size = UDim2.fromOffset(664, 56), TextSize = 17, Font = Enum.Font.GothamMedium, TextColor3 = MUTED, TextWrapped = true, TextXAlignment = LEFT })
local openParty = button(play, { Position = UDim2.fromOffset(28, 334), Size = UDim2.fromOffset(212, 66), TextSize = 20, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	view = "Party"
end)
local splits = false -- 파티가 한 팀에 다 못 들어가서 편을 나눠야 하는지
local start = button(play, { Position = UDim2.fromOffset(254, 334), Size = UDim2.fromOffset(438, 66), Text = "상대 찾기", TextSize = 26 }, function()
	if splits then
		view, atLeast = "Versus", size
		return
	end
	Remote:FireServer("Queue", size)
	if Pvp.onClose then
		Pvp.onClose()
	end
end)

---------------------------------------------------------------- 파티
local list = make("ScrollingFrame", { Position = UDim2.fromOffset(28, 74), Size = UDim2.fromOffset(664, 246), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, party)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
button(party, { Position = UDim2.fromOffset(28, 334), Size = UDim2.fromOffset(110, 66), Text = "이전", TextSize = 20, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	view = "Play"
end)
local leaveParty = button(party, { Position = UDim2.fromOffset(148, 334), Size = UDim2.fromOffset(130, 66), Text = "파티 나가기", TextSize = 19, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Remote:FireServer("LeaveParty")
end)
local call = button(party, { Position = UDim2.fromOffset(288, 334), Size = UDim2.fromOffset(200, 66), Text = "로블록스 친구 부르기", TextSize = 19 }, function()
	local ok = pcall(function()
		if not SocialService:CanSendGameInviteAsync(player) then
			error("초대할 수 없음")
		end
		-- 누가 불렀는지 적어 보내면, 들어온 친구를 서버가 내 파티에 넣어 줍니다
		SocialService:PromptGameInvite(player, make("ExperienceInviteOptions", { LaunchData = "party:" .. player.UserId }))
	end)
	if not ok and Pvp.toast then
		Pvp.toast("친구 부르기는 게임을 게시한 뒤에 쓸 수 있어요")
	end
end)

local openVersus = button(party, { Position = UDim2.fromOffset(498, 334), Size = UDim2.fromOffset(194, 66), Text = "우리끼리 대결", TextSize = 20 }, function()
	view, atLeast = "Versus", 1
end)

local rows = {}
local function row(i: number)
	if rows[i] then
		return rows[i]
	end
	local back = make("Frame", { LayoutOrder = i, Size = UDim2.new(1, -12, 0, 54), BackgroundColor3 = CARD, BorderSizePixel = 0 }, list)
	round(back, 8)
	local item = { frame = back, userId = 0 }
	item.name = text(back, { Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -140, 1, 0), TextSize = 20, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd })
	item.tag = text(back, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.fromOffset(110, 54), TextSize = 17, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right })
	item.invite = button(back, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(110, 40), Text = "초대", TextSize = 18 }, function()
		Remote:FireServer("Invite", item.userId)
	end)
	rows[i] = item
	return item
end

---------------------------------------------------------------- 편 나누기
local sideRows: { { any } } = { {}, {} }
for t, name in { "붉은 팀", "푸른 팀" } do
	local column = make("Frame", { Position = UDim2.fromOffset(28 + (t - 1) * 338, 92), Size = UDim2.fromOffset(326, 232), BackgroundColor3 = if t == 1 then RED else BLUE, BackgroundTransparency = 0.72, BorderSizePixel = 0 }, versus)
	round(column, 10)
	text(column, { Position = UDim2.fromOffset(12, 2), Size = UDim2.new(1, -24, 0, 30), Text = name, TextSize = 18, Font = Enum.Font.GothamBlack })
	for i = 1, Config.PartyMax do
		local item = { userId = 0 }
		item.button = button(column, { TextSize = 18, TextColor3 = PAPER, TextTruncate = Enum.TextTruncate.AtEnd, Visible = false }, function()
			Remote:FireServer("SwitchSide", item.userId)
		end)
		sideRows[t][i] = item
	end
end
local versusHint = text(versus, { Position = UDim2.fromOffset(28, 58), Size = UDim2.fromOffset(664, 28), TextSize = 16, Font = Enum.Font.GothamMedium, TextColor3 = MUTED, TextXAlignment = LEFT })
button(versus, { Position = UDim2.fromOffset(28, 334), Size = UDim2.fromOffset(130, 66), Text = "이전", TextSize = 20, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	view = "Party"
end)
local shuffle = button(versus, { Position = UDim2.fromOffset(170, 334), Size = UDim2.fromOffset(150, 66), Text = "편 섞기", TextSize = 20, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Remote:FireServer("ShuffleSides")
end)
local fight = button(versus, { Position = UDim2.fromOffset(332, 334), Size = UDim2.fromOffset(360, 66), TextSize = 24 }, function()
	Remote:FireServer("Versus", atLeast)
end)

---------------------------------------------------------------- 받은 초대
local popup = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 142), Size = UDim2.fromOffset(440, 122), BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true }, Ui.screen("Invite", 12))
round(popup, 12)
Ui.panel(popup)
make("UIStroke", { Color = GOLD, Thickness = 2 }, popup)
local popupText = text(popup, { Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 0, 40), TextSize = 18, TextWrapped = true })
local inviter, inviteUntil = 0, 0
button(popup, { Position = UDim2.fromOffset(20, 62), Size = UDim2.fromOffset(194, 44), Text = "들어가기", TextSize = 18 }, function()
	inviteUntil = 0
	Remote:FireServer("JoinParty", inviter)
end)
button(popup, { Position = UDim2.fromOffset(226, 62), Size = UDim2.fromOffset(194, 44), Text = "거절", TextSize = 18, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	inviteUntil = 0
end)
function Pvp.invited(info)
	inviter, inviteUntil = info.id, os.clock() + 28
	popupText.Text = Ui.t(info.name .. "님이 파티에 초대했어요")
end

---------------------------------------------------------------- 갱신
function Pvp.isLeader(): boolean
	local leader = player:GetAttribute("PartyLeader")
	return leader == nil or leader == player.UserId
end

local function able(item: TextButton, on: boolean)
	item.BackgroundColor3, item.TextColor3 = if on then GOLD else LINE, if on then INK else MUTED
	item.Active, item.Interactable = on, on
end

-- 편 나누기 화면. 이름을 누르면 반대편으로 가고, 모자란 자리는 봇으로 보여 줍니다
local function paintVersus(members: { Player }, lead: boolean)
	local sides: { { Player } } = { {}, {} }
	for _, member in members do
		table.insert(sides[if member:GetAttribute("PartySide") == 2 then 2 else 1], member)
	end
	local each = math.max(#sides[1], #sides[2], atLeast)
	local step = math.min(50, 194 / each)
	for t, list in sideRows do
		for i, item in list do
			local member = sides[t][i]
			local mine = member == player
			local can = member ~= nil and (lead or mine)
			item.userId = if member then member.UserId else 0
			item.button.Visible = i <= each
			item.button.Position = UDim2.fromOffset(10, 34 + (i - 1) * step)
			item.button.Size = UDim2.new(1, -20, 0, step - 5)
			item.button.Text = Ui.t(if member then member.DisplayName .. (if mine then " (나)" else "") else "봇")
			item.button.BackgroundColor3 = if not member then INK elseif t == 1 then RED else BLUE
			item.button.BackgroundTransparency = if member then 0 else 0.5
			item.button.TextColor3 = if member then PAPER else MUTED
			item.button.Active, item.button.Interactable = can, can
		end
	end
	local ready = #sides[1] > 0 and #sides[2] > 0
	versusHint.Text = Ui.t(if not ready then "두 편에 한 명씩은 있어야 해요"
		elseif lead then "이름을 누르면 편이 바뀌어요. 모자란 자리는 봇이 채워요."
		else "내 이름을 누르면 편이 바뀌어요. 파티장이 시작해요.")
	fight.Text = Ui.t(each .. " 대 " .. each .. " 시작")
	able(fight, lead and ready)
	shuffle.Visible = lead
end

local paintAt, painted = 0, ""
function Pvp.update(visible: boolean, inMatch: boolean)
	popup.Visible = not inMatch and os.clock() < inviteUntil
	frame.Visible = visible
	if not visible then
		view = "Play" -- 다음에 열면 인원 고르기부터
		return
	elseif os.clock() < paintAt and painted == view then
		return
	end
	paintAt = os.clock() + 0.15
	local leader = player:GetAttribute("PartyLeader")
	local members, others = {}, {}
	for _, other in Players:GetPlayers() do
		if other == player or (leader and other:GetAttribute("PartyLeader") == leader) then
			table.insert(members, other)
		else
			table.insert(others, other)
		end
	end
	if view == "Versus" and #members < 2 then
		view = "Party" -- 모두 나가면 나눌 편이 없습니다
	end
	painted = view
	play.Visible, party.Visible, versus.Visible = view == "Play", view == "Party", view == "Versus"
	title.Text = Ui.t(if view == "Versus" then "편 나누기" elseif view == "Party" then "내 파티  " .. #members .. "명" else "플레이어와의 대결")
	openParty.Text = Ui.t(if leader then "파티 " .. #members .. "명" else "친구와 하기")
	leaveParty.Visible, openVersus.Visible = leader ~= nil, #members > 1
	call.Size = UDim2.fromOffset(if #members > 1 then 200 else 404, 66)
	local lead = Pvp.isLeader()
	if view == "Versus" then
		paintVersus(members, lead)
		return
	end
	local index = 0
	for _, group in { members, others } do
		for _, other in group do
			index += 1
			local item = row(index)
			item.frame.Visible = true
			item.userId = other.UserId
			item.name.Text = Ui.t(other.DisplayName .. (if other == player then " (나)" else ""))
			local mine = group == members
			local taken = other:GetAttribute("PartyLeader") ~= nil
			item.name.TextColor3 = if mine then PAPER else MUTED
			item.tag.Text = Ui.t(if mine then (if leader == other.UserId then "파티장" elseif leader then "파티원" else "")
				elseif taken then "다른 파티" elseif other:GetAttribute("MatchId") then "대전 중" else "")
			item.invite.Visible = not mine and lead and item.tag.Text == "" and #members < Config.PartyMax
		end
	end
	for i = index + 1, #rows do
		rows[i].frame.Visible = false
	end
	for count, item in sizes do
		item.BackgroundColor3 = if count == size then GOLD else CARD
		item.TextColor3 = if count == size then INK else PAPER
	end
	local free = size == "FFA"
	splits = not free and size > 1 and #members > size and #members <= size * 2
	local fits = free or splits or #members <= size or (size == 1 and #members == 2)
	hint.Text = Ui.t(if not lead then "파티장이 시작하면 함께 들어가요."
		elseif not fits then "파티가 " .. #members .. "명이라 이 인원으로는 할 수 없어요."
		elseif free then "먼저 " .. Config.FreeForAll.KillsToWin .. "명을 쓰러뜨리면 1등! 파티원끼리도 서로 적이에요. 빈자리는 봇이 채워요."
		elseif splits then "파티원 " .. #members .. "명이 편을 나눠 서로 겨뤄요. 편은 마음대로 바꿀 수 있어요."
		elseif size == 1 and #members == 2 then "파티원과 둘이서 겨룹니다."
		elseif size == 1 then "다른 사람 한 명과 겨룹니다."
		else "파티는 같은 팀이 됩니다. 사람이 모자라면 봇으로 채워 바로 시작할 수 있어요.")
	start.Text = Ui.t(if splits then "편 나누기" else "상대 찾기")
	able(start, lead and fits)
end

return Pvp
