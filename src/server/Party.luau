-- 파티: 같은 서버에 있는 친구를 초대해 같은 팀으로 싸웁니다
-- 파티 상태는 플레이어 속성 PartyLeader(파티장 UserId)로 모두에게 보입니다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remote = ReplicatedStorage.Remotes.Lobby

local Party = {}
local MAX = 5
local invites: { [Player]: { [number]: number } } = {} -- 받은 초대: 파티장 UserId -> 만료 시각

-- 파티장이 맨 앞. 파티가 없으면 자기 자신만
function Party.members(player: Player): { Player }
	local leader = player:GetAttribute("PartyLeader")
	if not leader then
		return { player }
	end
	local list = {}
	for _, other in Players:GetPlayers() do
		if other:GetAttribute("PartyLeader") == leader then
			table.insert(list, if other.UserId == leader then 1 else #list + 1, other)
		end
	end
	return list
end

function Party.isLeader(player: Player): boolean
	local leader = player:GetAttribute("PartyLeader")
	return leader == nil or leader == player.UserId
end

function Party.invite(player: Player, userId: any): string
	local target = type(userId) == "number" and Players:GetPlayerByUserId(userId)
	if not target or target == player then
		return "그 사람은 지금 이 서버에 없어요"
	elseif not Party.isLeader(player) then
		return "파티장만 초대할 수 있어요"
	elseif #Party.members(player) >= MAX then
		return "파티는 " .. MAX .. "명까지예요"
	elseif target:GetAttribute("PartyLeader") then
		return target.DisplayName .. "님은 이미 다른 파티에 있어요"
	elseif target:GetAttribute("MatchId") then
		return target.DisplayName .. "님은 지금 대전 중이에요"
	end
	invites[target] = invites[target] or {}
	invites[target][player.UserId] = os.clock() + 30
	Remote:FireClient(target, "Invite", { id = player.UserId, name = player.DisplayName })
	return target.DisplayName .. "님을 초대했어요"
end

function Party.join(player: Player, leaderId: any): string
	local mine = invites[player]
	if type(leaderId) ~= "number" or not mine or (mine[leaderId] or 0) < os.clock() then
		return "초대 시간이 지났어요"
	end
	mine[leaderId] = nil
	local leader = Players:GetPlayerByUserId(leaderId)
	if not leader or not Party.isLeader(leader) then
		return "파티가 없어졌어요"
	elseif player:GetAttribute("PartyLeader") then
		return "이미 파티에 있어요"
	elseif #Party.members(leader) >= MAX then
		return "파티가 가득 찼어요"
	end
	leader:SetAttribute("PartyLeader", leader.UserId)
	player:SetAttribute("PartyLeader", leader.UserId)
	return leader.DisplayName .. "님의 파티에 들어갔어요"
end

-- 파티장이 나가면 다음 사람이 이어받고, 혼자 남으면 파티가 없어집니다
function Party.leave(player: Player)
	local rest = Party.members(player)
	local wasLeader = Party.isLeader(player)
	player:SetAttribute("PartyLeader", nil)
	local i = table.find(rest, player)
	if i then
		table.remove(rest, i)
	end
	if #rest == 1 then
		rest[1]:SetAttribute("PartyLeader", nil)
	elseif wasLeader and #rest > 1 then
		local id = rest[1].UserId
		for _, other in rest do
			other:SetAttribute("PartyLeader", id)
		end
	end
end

function Party.forget(player: Player)
	Party.leave(player)
	invites[player] = nil
end

return Party
