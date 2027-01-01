-- 플레이어와의 대결 화면: 인원 고르기, 파티 초대(따로 여는 화면), 받은 초대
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
local size: any = 1 -- 1, 3, 4, 5 또는 "FFA"(개인전)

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
-- 휴대폰에서도 크게 보이게 인원 고르기와 파티를 따로 보여 줍니다
local partyOpen = false
local function page(): Frame
	return make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, frame)
end
local play, party = page(), page()

---------------------------------------------------------------- 인원
local sizes: { [any]: TextButton } = {}
for i, count in { 1, 3, 4, 5, "FFA" } do
	local free = count == "FFA"
	sizes[count] = button(play, { Position = UDim2.fromOffset(28 + ((i - 1) % 3) * 226, 74 + ((i - 1) // 3) * 94), Size = UDim2.fromOffset(if free then 438 else 212, 84), RichText = true, TextSize = 26,
		Text = if free then "개인전\n<font size=\"16\">" .. Config.FreeForAll.Players .. "명이 모두 서로 적</font>"
			else count .. " 대 " .. count .. "\n<font size=\"16\">" .. (if count == 1 then "혼자서 겨루기" else count .. "명이 한 팀") .. "</font>" }, function()
		size = count
	end)
end
local hint = text(play, { Position = UDim2.fromOffset(28, 264), Size = UDim2.fromOffset(664, 56), TextSize = 17, Font = Enum.Font.GothamMedium, TextColor3 = MUTED, TextWrapped = true, TextXAlignment = LEFT })
local openParty = button(play, { Position = UDim2.fromOffset(28, 334), Size = UDim2.fromOffset(212, 66), TextSize = 20, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	partyOpen = true
end)
local start = button(play, { Position = UDim2.fromOffset(254, 334), Size = UDim2.fromOffset(438, 66), Text = "상대 찾기", TextSize = 26 }, function()
	Remote:FireServer("Queue", size)
	if Pvp.onClose then
		Pvp.onClose()
	end
end)

---------------------------------------------------------------- 파티
local list = make("ScrollingFrame", { Position = UDim2.fromOffset(28, 74), Size = UDim2.fromOffset(664, 246), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, party)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
button(party, { Position = UDim2.fromOffset(28, 334), Size = UDim2.fromOffset(150, 66), Text = "이전", TextSize = 20, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	partyOpen = false
end)
local leaveParty = button(party, { Position = UDim2.fromOffset(190, 334), Size = UDim2.fromOffset(170, 66), Text = "파티 나가기", TextSize = 19, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Remote:FireServer("LeaveParty")
end)
button(party, { Position = UDim2.fromOffset(372, 334), Size = UDim2.fromOffset(320, 66), Text = "로블록스 친구 부르기", TextSize = 21 }, function()
	local ok = pcall(function()
		if not SocialService:CanSendGameInviteAsync(player) then
			error("초대할 수 없음")
		end
		SocialService:PromptGameInvite(player)
	end)
	if not ok and Pvp.toast then
		Pvp.toast("친구 부르기는 게임을 게시한 뒤에 쓸 수 있어요")
	end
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

local paintAt = 0
function Pvp.update(visible: boolean, inMatch: boolean)
	popup.Visible = not inMatch and os.clock() < inviteUntil
	frame.Visible = visible
	if not visible then
		partyOpen = false -- 다음에 열면 인원 고르기부터
		return
	elseif os.clock() < paintAt and party.Visible == partyOpen then
		return
	end
	play.Visible, party.Visible = not partyOpen, partyOpen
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
	title.Text = Ui.t(if partyOpen then "내 파티  " .. #members .. "명" else "플레이어와의 대결")
	openParty.Text = Ui.t(if leader then "파티 " .. #members .. "명" else "친구와 하기")
	leaveParty.Visible = leader ~= nil
	local lead = Pvp.isLeader()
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
			item.invite.Visible = not mine and lead and item.tag.Text == "" and #members < 5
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
	local fits = free or #members <= size or (size == 1 and #members == 2)
	hint.Text = Ui.t(if not lead then "파티장이 시작하면 함께 들어가요."
		elseif not fits then "파티가 " .. #members .. "명이라 이 인원으로는 할 수 없어요."
		elseif free then "먼저 " .. Config.FreeForAll.KillsToWin .. "명을 쓰러뜨리면 1등! 파티원끼리도 서로 적이에요. 빈자리는 봇이 채워요."
		elseif size == 1 and #members == 2 then "파티원과 둘이서 겨룹니다."
		elseif size == 1 then "다른 사람 한 명과 겨룹니다."
		else "파티는 같은 팀이 됩니다. 사람이 모자라면 봇으로 채워 바로 시작할 수 있어요.")
	start.BackgroundColor3 = if lead and fits then GOLD else LINE
	start.TextColor3 = if lead and fits then INK else MUTED
	start.Active = lead and fits
	start.Interactable = lead and fits
end

return Pvp
