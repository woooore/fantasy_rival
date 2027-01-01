-- PVP 대기열. 인원수(1~5)별로 파티 단위로 모아 두 팀을 만들고, 개인전("FFA")은 모두를 한 판에 넣습니다
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local FreeForAll = require(script.Parent.FreeForAll)
local Lobby = require(script.Parent.Lobby)
local Match = require(script.Parent.Match)
local Party = require(script.Parent.Party)

local Queue = {}
local FFA = "FFA"
local NO_ARENA = "빈 투기장이 없어요. 잠시 후 다시 해 주세요"
type Entry = { players: { Player }, at: number }
local waiting: { [any]: { Entry } } = { [1] = {}, [2] = {}, [3] = {}, [4] = {}, [5] = {}, [FFA] = {} }

local function find(player: Player): (any, number?)
	for size, entries in waiting do
		for i, entry in entries do
			if table.find(entry.players, player) then
				return size, i
			end
		end
	end
	return nil, nil
end

local function publishNotice()
	local bestSize, bestCount, leaderName = nil, 0, ""
	for _, size in { 1, 2, 3, 4, 5, FFA } :: { any } do
		local entries = waiting[size]
		local total = 0
		for _, entry in entries do
			total += #entry.players
		end
		if total > 0 and not bestSize then
			bestSize, bestCount = size, total
			local first = entries[1] and entries[1].players[1]
			leaderName = if first then first.DisplayName else ""
		end
	end
	if bestSize then
		ReplicatedStorage:SetAttribute("OpenQueueSize", bestSize)
		ReplicatedStorage:SetAttribute("OpenQueueCount", bestCount)
		ReplicatedStorage:SetAttribute("QueueNotice", string.format("%s님 등 %d명이 %s을 기다리고 있어요!", leaderName, bestCount, if bestSize == FFA then "개인전" else bestSize .. "대" .. bestSize .. " 대결"))
	else
		ReplicatedStorage:SetAttribute("OpenQueueSize", nil)
		ReplicatedStorage:SetAttribute("OpenQueueCount", nil)
		ReplicatedStorage:SetAttribute("QueueNotice", "")
	end
end

function Queue.leave(player: Player)
	local size, i = find(player)
	if size and i then
		for _, member in waiting[size][i].players do
			member:SetAttribute("Queued", nil)
			member:SetAttribute("QueueSize", nil)
		end
		table.remove(waiting[size], i)
		publishNotice()
	end
end

local function free(players: { Player }): boolean
	for _, player in players do
		if player:GetAttribute("MatchId") or Lobby.spawning[player] then
			return false
		end
	end
	return true
end

function Queue.join(player: Player, size: any): string?
	if (type(size) ~= "number" and size ~= FFA) or not waiting[size] then
		return nil
	elseif not Party.isLeader(player) then
		return "파티장만 시작할 수 있어요"
	end
	local members = Party.members(player)
	if not free(members) then
		return "파티원이 아직 대전 중이에요"
	end
	for _, member in members do
		Queue.leave(member)
	end
	if size == 1 and #members == 2 then
		-- 둘이 파티면 서로 1대1
		return if Match.start("PVP", { { members[1] }, { members[2] } }, 1) then nil else NO_ARENA
	elseif size ~= FFA and #members > size then
		return "파티가 " .. #members .. "명이라 " .. size .. "대" .. size .. "에는 들어갈 수 없어요"
	end
	table.insert(waiting[size], { players = members, at = os.clock() })
	for _, member in members do
		member:SetAttribute("Queued", Workspace:GetServerTimeNow())
		member:SetAttribute("QueueSize", size)
	end
	publishNotice()
	return nil
end

-- 파티원끼리 편을 나눠 겨룹니다. 기다리지 않고 바로 시작하고, 모자란 자리는 봇이 채웁니다
function Queue.versus(player: Player, atLeast: any): string?
	if not Party.isLeader(player) then
		return "파티장만 시작할 수 있어요"
	end
	local members, sides = Party.members(player), Party.sides(player)
	if not free(members) then
		return "파티원이 아직 대전 중이에요"
	elseif #sides[1] == 0 or #sides[2] == 0 then
		return "두 편에 한 명씩은 있어야 해요"
	end
	local size = math.max(#sides[1], #sides[2], if table.find({ 2, 3, 4, 5 }, atLeast) then atLeast else 1)
	for _, member in members do
		Queue.leave(member)
	end
	return if Match.start("PVP", sides, size) then nil else NO_ARENA
end

-- 대전에 들어간 사람들을 대기열에서 뺍니다
local function finish(size: any, entries: { Entry })
	for _, entry in entries do
		for _, player in entry.players do
			player:SetAttribute("Queued", nil)
			player:SetAttribute("QueueSize", nil)
		end
		local i = table.find(waiting[size], entry)
		if i then
			table.remove(waiting[size], i)
		end
	end
	publishNotice()
end

local function launch(size: number, entries: { Entry }, a: { Player }, b: { Player }): boolean
	if not Match.start("PVP", { a, b }, size) then
		return false
	end
	finish(size, entries)
	return true
end

-- 개인전: 앞에서부터 자리가 되는 만큼 넣고 시작합니다. 빈자리는 봇이 채웁니다
local function launchFree(entries: { Entry }): boolean
	local used: { Entry }, players: { Player } = {}, {}
	for _, entry in entries do
		if free(entry.players) and #players + #entry.players <= Config.FreeForAll.Players then
			table.insert(used, entry)
			table.move(entry.players, 1, #entry.players, #players + 1, players)
		end
	end
	if #players == 0 or not FreeForAll.start(players) then
		return false
	end
	finish(FFA, used)
	return true
end

-- 먼저 온 파티부터 두 팀에 정확히 size명씩 넣는 방법을 찾습니다. 파티는 갈라지지 않습니다
local function split(entries: { Entry }, size: number)
	local limit = math.min(#entries, 12)
	local function try(i: number, a: { Entry }, b: { Entry }, na: number, nb: number)
		if na == size and nb == size then
			return a, b
		elseif i > limit then
			return nil, nil
		end
		local count = #entries[i].players
		for _, choice in { "a", "b", "skip" } do
			if choice == "a" and na + count <= size then
				local x = table.clone(a)
				table.insert(x, entries[i])
				local ra, rb = try(i + 1, x, b, na + count, nb)
				if ra then return ra, rb end
			elseif choice == "b" and nb + count <= size then
				local x = table.clone(b)
				table.insert(x, entries[i])
				local ra, rb = try(i + 1, a, x, na, nb + count)
				if ra then return ra, rb end
			elseif choice == "skip" then
				local ra, rb = try(i + 1, a, b, na, nb)
				if ra then return ra, rb end
			end
		end
		return nil, nil
	end
	return try(1, {}, {}, 0, 0)
end

local function flatten(entries: { Entry }): { Player }
	local list = {}
	for _, entry in entries do
		for _, player in entry.players do
			table.insert(list, player)
		end
	end
	return list
end

function Queue.step()
	for size, entries in waiting do
		local total = 0
		for _, entry in entries do
			total += #entry.players
		end
		if size == FFA then
			if total >= Config.FreeForAll.Players or (total >= 2 and os.clock() - entries[1].at >= Config.FreeForAll.GatherTime) then
				launchFree(entries)
			end
		elseif total >= size * 2 then
			local a, b = split(entries, size)
			if a and b then
				local used = table.clone(a)
				table.move(b, 1, #b, #used + 1, used)
				local pa, pb = flatten(a), flatten(b)
				if free(pa) and free(pb) then
					launch(size, used, pa, pb)
				end
			end
		end
	end
end

-- 사람이 모자랄 때: 같은 대기열 사람들을 모으고 빈자리는 봇으로 채워 바로 시작
function Queue.fill(player: Player): string?
	local size, index = find(player)
	if not size or not index or size == 1 then
		return nil
	elseif not Party.isLeader(player) then
		return "파티장만 시작할 수 있어요"
	end
	local order = { waiting[size][index] }
	for i, entry in waiting[size] do
		if i ~= index then
			table.insert(order, entry)
		end
	end
	if size == FFA then
		return if launchFree(order) then nil else NO_ARENA
	end
	local used: { Entry } = {}
	local teams: { { Player } } = { {}, {} }
	for _, entry in order do
		-- 사람이 적은 팀부터 넣어 양쪽을 비슷하게
		local first = if #teams[1] <= #teams[2] then 1 else 2
		for _, t in { first, 3 - first } do
			if free(entry.players) and #teams[t] + #entry.players <= size then
				table.move(entry.players, 1, #entry.players, #teams[t] + 1, teams[t])
				table.insert(used, entry)
				break
			end
		end
	end
	if #used == 0 or not launch(size, used, teams[1], teams[2]) then
		return NO_ARENA
	end
	return nil
end

return Queue
