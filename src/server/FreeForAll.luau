-- 개인전 하나의 진행: 맵 투표 -> 직업 선택 -> 모두가 적인 난전(쓰러지면 다시 나옴) -> 순위와 보상
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Arenas = require(script.Parent.Arenas)
local Bot = require(script.Parent.Bot)
local Combat = require(script.Parent.Combat)
local Lobby = require(script.Parent.Lobby)
local Match = require(script.Parent.Match)
local Profile = require(script.Parent.Profile)
local SPOTS = require(script.Parent.spawns) :: any -- 맵마다 다시 나올 자리. tools/make_spawns.py가 만듭니다

local FreeForAll = {}
local rng = Random.new()
local nextId = 0

-- 순위: 처치가 많은 순, 같으면 덜 쓰러진 순
local function ranking(s)
	local list = table.clone(s.entrants)
	table.sort(list, function(a, b)
		if a.kills ~= b.kills then
			return a.kills > b.kills
		elseif a.deaths ~= b.deaths then
			return a.deaths < b.deaths
		end
		return a.team < b.team
	end)
	return list
end

local function publish(s)
	local board = {}
	for i, e in ranking(s) do
		board[i] = { name = e.name, kills = e.kills, team = e.team }
	end
	s.state:SetAttribute("Board", HttpService:JSONEncode(board))
end

-- 살아 있는 상대에게서 먼 자리를 고릅니다
local function pickSpot(s): CFrame
	local best, bestScore = 1, -math.huge
	local list = SPOTS[s.arena.map]
	local center = s.arena.center
	for i, at in list do
		local pos = center + Vector3.new(at[1], at[2], at[3])
		local nearest = 90
		for _, f in s.match.fighters do
			if Combat.isAlive(f) then
				nearest = math.min(nearest, (f.root.Position - pos).Magnitude)
			end
		end
		local score = nearest + rng:NextNumber(0, 15)
		if os.clock() - (s.usedAt[i] or -100) < 3 then
			score -= 200 -- 방금 다른 사람이 나온 자리
		end
		if score > bestScore then
			best, bestScore = i, score
		end
	end
	s.usedAt[best] = os.clock()
	local at = list[best]
	local pos = center + Vector3.new(at[1], at[2] + 3.4, at[3])
	return CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z))
end

local function drop(s, e)
	local f = e.f
	e.f, e.bot = nil, nil
	if f then
		local i = table.find(s.match.fighters, f)
		if i then
			table.remove(s.match.fighters, i)
		end
		if not e.player then
			f.model:Destroy()
		end
	end
	if e.player then
		Match.removeCharacter(e.player)
	end
end

local function spawn(s, e)
	e.spawning = true
	task.spawn(function()
		local ok, err = pcall(function()
			drop(s, e)
			local class: string, model: Model
			if e.player then
				e.player:LoadCharacterAsync()
				class = Lobby.picks[e.player] or "Warrior"
				model = e.player.Character
			else
				local open = Config.openClasses()
				class = open[rng:NextInteger(1, #open)]
				model = Bot.createModel(class)
				model.Parent = Workspace
			end
			model:WaitForChild("HumanoidRootPart")
			model:PivotTo(pickSpot(s))
			local f = Combat.newFighter(s.match, e.team, model, class, e.player, e.player and Profile.look(e.player, class))
			if e.player then
				local move, awake = Profile.skills(e.player, class)
				Combat.learn(f, move, awake, true)
			end
			model:SetAttribute("Label", e.name)
			e.f = f
			if s.match.live then
				-- 나오자마자 맞지 않게 잠깐 보호합니다
				f.safeUntil = Workspace:GetServerTimeNow() + Config.FreeForAll.Protect
				local bubble = Instance.new("ForceField")
				bubble.Parent = model
				task.delay(Config.FreeForAll.Protect, bubble.Destroy, bubble)
			end
			if not e.player then
				e.bot = Bot.new(f)
			end
		end)
		if ok then
			if e.player then
				e.player:SetAttribute("RespawnAt", nil)
			end
		else
			if not e.player or e.player.Parent == Players then
				warn("개인전 캐릭터 생성 실패:", err)
			end
			e.respawnAt = os.clock() + 2
		end
		e.spawning = false
	end)
end

-- 불러오는 중인 캐릭터가 모두 나올 때까지 기다립니다
local function settle(s)
	local deadline = os.clock() + 12
	for _, e in s.entrants do
		while e.spawning and os.clock() < deadline do
			task.wait()
		end
	end
end

-- 나간 사람을 정리하고, 계속할 수 있으면 true
local function check(s): boolean
	for i = #s.entrants, 1, -1 do
		local e = s.entrants[i]
		local player = e.player
		if player and not e.spawning and (Match.isLeft(player) or player.Parent ~= Players) then
			table.remove(s.entrants, i)
			local k = table.find(s.everyone, player)
			if k then
				table.remove(s.everyone, k)
			end
			drop(s, e)
			Match.sendBack(player, s.fought)
			publish(s)
		end
	end
	return #s.everyone > 0 and #s.entrants > 1
end

local function run(s)
	local rules, reward = Config.FreeForAll, Config.Economy.FFA
	local state = s.state
	local function phase(name: string, message: string, seconds: number?)
		state:SetAttribute("Message", message)
		state:SetAttribute("EndsAt", if seconds then Workspace:GetServerTimeNow() + seconds else 0)
		state:SetAttribute("Phase", name)
	end
	local function going(): boolean
		return check(s)
	end
	local function pause(seconds: number): boolean
		local deadline = os.clock() + seconds
		while os.clock() < deadline do
			if not going() then
				return false
			end
			task.wait(0.1)
		end
		return going()
	end

	publish(s)
	if not Match.voteMap(state, s.everyone, s.arena, phase, going) or not pause(1.6) then
		return
	end
	phase("Pick", Config.Maps[s.arena.map].Name .. ": 직업을 고르세요", Config.Match.PickTime)
	if not pause(Config.Match.PickTime) then
		return
	end
	for _, e in s.entrants do
		spawn(s, e)
	end
	settle(s)
	phase("Countdown", "준비!", Config.Match.Countdown)
	if not pause(Config.Match.Countdown) then
		return
	end

	local winner = nil
	s.match.onKill = function(attacker)
		for _, e in s.entrants do
			if attacker and e.team == attacker.team and not winner then
				e.kills += 1
				if e.player then
					Profile.addGold(e.player, reward.Kill)
				end
				if e.kills >= rules.KillsToWin then
					winner = e
				end
				publish(s)
			end
		end
	end
	s.fought = true
	s.match.live = true
	phase("Fight", "", rules.Time)
	local ends = os.clock() + rules.Time
	while not winner and os.clock() < ends and going() do
		for _, e in s.entrants do
			if e.spawning then
				continue
			elseif e.respawnAt then
				if os.clock() >= e.respawnAt then
					e.respawnAt = nil
					spawn(s, e)
				end
			elseif e.f and not Combat.isAlive(e.f) then
				e.deaths += 1
				e.respawnAt = os.clock() + rules.Respawn
				if e.player then
					e.player:SetAttribute("RespawnAt", Workspace:GetServerTimeNow() + rules.Respawn)
				end
				publish(s)
			elseif e.bot then
				e.bot:update()
			end
		end
		RunService.Heartbeat:Wait()
	end
	s.match.live = false
	s.match.onKill = nil
	going()
	if #s.everyone == 0 then
		return
	end

	local ranks = ranking(s)
	for i, e in ranks do
		if e.player then
			local gold = reward.Rank[i] or reward.Finish
			Profile.addGold(e.player, gold)
			state:SetAttribute("Gold" .. e.player.UserId, gold)
			state:SetAttribute("Rank" .. e.player.UserId, i)
		end
	end
	phase("MatchEnd", ranks[1].name .. " 1등!", 6)
	local deadline = os.clock() + 6
	while os.clock() < deadline and #s.everyone > 0 do
		going()
		task.wait(0.1)
	end
end

function FreeForAll.start(players: { Player }): boolean
	local arena = Arenas.acquire()
	if not arena then
		return false
	end
	nextId += 1
	local state = Instance.new("Folder")
	state.Name = "F" .. nextId
	state:SetAttribute("Mode", "FFA")
	state:SetAttribute("Phase", "Vote")
	state:SetAttribute("Center", arena.center)
	state:SetAttribute("Map", arena.map)
	state.Parent = ReplicatedStorage.Matches

	local everyone = table.clone(players)
	local s: any = {
		state = state, arena = arena, everyone = everyone, match = Combat.newMatch(everyone),
		entrants = {}, usedAt = {}, fought = false,
	}
	-- 한 명이 한 팀이라 모두가 서로 적입니다. 빈자리는 봇이 채웁니다
	for team = 1, math.max(#players, Config.FreeForAll.Players) do
		local player = players[team]
		table.insert(s.entrants, {
			team = team, player = player, kills = 0, deaths = 0,
			name = if player then player.DisplayName else "봇 " .. (team - #players),
		})
		if player then
			Match.enter(player, state.Name, team)
		end
	end
	task.spawn(function()
		local ok, err = pcall(run, s)
		if not ok then
			warn("개인전 진행 오류:", err)
		end
		s.match.live = false
		settle(s)
		Combat.reset(s.match)
		for _, e in s.entrants do
			drop(s, e)
		end
		for _, player in table.clone(everyone) do
			Match.sendBack(player, s.fought)
		end
		Combat.endMatch(s.match)
		Arenas.release(arena)
		state:Destroy()
	end)
	return true
end

return FreeForAll
