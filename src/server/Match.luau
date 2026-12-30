-- 대전 하나의 진행 (1대1 ~ 5대5): 직업 선택 -> 카운트다운 -> 전투 -> 결과. 여러 개가 동시에 돌아갑니다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Arenas = require(script.Parent.Arenas)
local Bot = require(script.Parent.Bot)
local Combat = require(script.Parent.Combat)
local Lobby = require(script.Parent.Lobby)
local Profile = require(script.Parent.Profile)

local Match = {}
local rng = Random.new()
local nextId = 0
local bots = {} -- 모든 대전의 봇
local left: { [Player]: boolean } = {} -- 나가기를 누른 사람

type Team = { players: { Player }, bots: number, name: string, wins: number }

function Match.leave(player: Player)
	if player:GetAttribute("MatchId") then
		left[player] = true
	end
end

function Match.step()
	for _, bot in bots do
		bot:update()
	end
end

local function sendBack(player: Player)
	left[player] = nil
	if player.Parent == Players then
		player:SetAttribute("MatchId", nil)
		task.spawn(Lobby.spawn, player)
	end
end

local function removeCharacter(player: Player)
	if player.Character then
		player.Character:Destroy()
		player.Character = nil
	end
end

local function run(mode: string, teams: { Team }, size: number, arena, state: Folder)
	local rules = Config.Match
	local everyone: { Player } = {} -- 효과를 받을 사람 목록 (나가면 빠짐)
	for _, team in teams do
		for _, player in team.players do
			table.insert(everyone, player)
		end
	end
	local match = Combat.newMatch(everyone)
	local vsBots = mode == "Practice"

	local function phase(name: string, message: string, seconds: number?)
		state:SetAttribute("Phase", name)
		state:SetAttribute("Message", message)
		state:SetAttribute("EndsAt", if seconds then Workspace:GetServerTimeNow() + seconds else 0)
	end
	-- 나간 사람을 정리하고, 양 팀에 아직 싸울 사람이 있는지 확인합니다
	local function check(): boolean
		for _, team in teams do
			for i = #team.players, 1, -1 do
				local player = team.players[i]
				if left[player] or player.Parent ~= Players then
					table.remove(team.players, i)
					local e = table.find(everyone, player)
					if e then
						table.remove(everyone, e)
					end
					for k = #match.fighters, 1, -1 do
						if match.fighters[k].player == player then
							table.remove(match.fighters, k)
						end
					end
					if player.Parent == Players then
						removeCharacter(player)
					end
					sendBack(player)
				end
			end
		end
		return #teams[1].players + teams[1].bots > 0 and #teams[2].players + teams[2].bots > 0 and #everyone > 0
	end
	local function pause(seconds: number): boolean
		local deadline = os.clock() + seconds
		while os.clock() < deadline do
			if not check() then
				return false
			end
			task.wait(0.1)
		end
		return check()
	end
	local function clear()
		Combat.reset(match)
		for i = #bots, 1, -1 do
			if bots[i].f.match == match then
				bots[i].f.model:Destroy()
				table.remove(bots, i)
			end
		end
		for _, player in everyone do
			removeCharacter(player)
		end
	end
	local function spawnFighter(t: number, index: number, count: number, player: Player?)
		local side = (index - (count + 1) / 2) * 5
		local spot = arena.model["Spawn" .. t].CFrame * CFrame.new(side, 3.2, 0)
		local class = if player then Lobby.picks[player] or "Warrior" else Config.Order[rng:NextInteger(1, #Config.Order)]
		local model: Model
		if player then
			player:LoadCharacterAsync()
			model = player.Character :: Model
		else
			model = Bot.createModel(class)
			model.Parent = Workspace
		end
		local root = model:WaitForChild("HumanoidRootPart") :: BasePart
		model:PivotTo(spot)
		root.Anchored = player ~= nil -- 카운트다운 동안 고정
		local f = Combat.newFighter(match, t, model, class, player, player and Profile.look(player, class))
		model:SetAttribute("Label", if player then player.DisplayName else "봇")
		if not player then
			table.insert(bots, Bot.new(f))
		end
	end
	-- 팀별로 남은 사람 수와 체력 비율
	local function standing(): ({ number }, { number })
		local alive, health = { 0, 0 }, { 0, 0 }
		for _, f in match.fighters do
			if Combat.isAlive(f) then
				alive[f.team] += 1
				health[f.team] += f.hum.Health / f.hum.MaxHealth
			end
		end
		return alive, health
	end
	local function playRound(): number?
		-- 캐릭터는 한꺼번에 불러옵니다
		local pending = 0
		for t, team in teams do
			local count = #team.players + team.bots
			for i = 1, count do
				pending += 1
				task.spawn(function()
					local ok, err = pcall(spawnFighter, t, i, count, team.players[i])
					if not ok then
						warn("캐릭터 생성 실패:", err)
					end
					pending -= 1
				end)
			end
		end
		local deadline = os.clock() + 15
		while pending > 0 and os.clock() < deadline do
			task.wait()
		end
		phase("Countdown", "준비!", rules.Countdown)
		pause(rules.Countdown)
		for _, f in match.fighters do
			if f.player and f.root.Parent then
				f.root.Anchored = false
			end
		end
		match.live = true
		phase("Fight", "", rules.RoundTime)
		local ends = os.clock() + rules.RoundTime
		local winner: number? = nil
		while true do
			local ok = check()
			local alive, health = standing()
			state:SetAttribute("A1", alive[1])
			state:SetAttribute("A2", alive[2])
			if alive[1] == 0 or alive[2] == 0 or not ok then
				winner = if alive[1] > 0 then 1 elseif alive[2] > 0 then 2 else nil
				break
			elseif os.clock() >= ends then
				winner = if math.abs(health[1] - health[2]) < 0.01 then nil elseif health[1] > health[2] then 1 else 2
				break
			end
			RunService.Heartbeat:Wait()
		end
		match.live = false
		return winner
	end

	for t, team in teams do
		state:SetAttribute("N" .. t, team.name)
		state:SetAttribute("S" .. t, 0)
	end
	state:SetAttribute("Mode", mode)
	state:SetAttribute("Size", size)
	local reward = Config.Economy[mode]
	local complete = true
	local ok, err = pcall(function()
		for round = 1, rules.MaxRounds do
			state:SetAttribute("Round", round)
			if round > 1 or not vsBots then
				phase("Pick", Config.Maps[arena.map].Name .. (if round > 1 then ": 직업을 바꿀 수 있어요" else ": 직업을 고르세요"), rules.PickTime)
				if not pause(rules.PickTime) then
					complete = false
					break
				end
			end
			local winner = playRound()
			if not check() then
				complete = false
				clear()
				break
			end
			if winner then
				teams[winner].wins += 1
				state:SetAttribute("S" .. winner, teams[winner].wins)
				for _, player in teams[winner].players do
					Profile.addGold(player, reward.Round)
				end
			end
			phase("RoundEnd", if winner then teams[winner].name .. " 라운드 승리!" else "무승부!", 3)
			local going = pause(3)
			clear()
			if not going then
				complete = false
				break
			end
			if math.max(teams[1].wins, teams[2].wins) >= rules.WinsNeeded then
				break
			end
		end
	end)
	if not ok then
		warn("대전 진행 오류:", err)
	end
	clear()
	check()

	local champion: number? = nil
	if ok and complete then
		champion = if teams[1].wins > teams[2].wins then 1 elseif teams[2].wins > teams[1].wins then 2 else nil
	elseif ok and not vsBots then
		-- 상대 팀이 모두 나갔을 때
		champion = if #teams[1].players > 0 then 1 elseif #teams[2].players > 0 then 2 else nil
	end
	if #everyone > 0 then
		for t, team in teams do
			for _, player in team.players do
				local gold = if not ok then 0 elseif champion == t then reward.Win elseif complete then reward.Finish else 0
				Profile.addGold(player, gold)
				state:SetAttribute("Gold" .. player.UserId, gold)
			end
		end
		phase("MatchEnd", if not ok then "문제가 생겨 대전을 끝냈어요"
			elseif not complete then "상대가 모두 나가서 승리했어요!"
			elseif champion then teams[champion].name .. " 최종 승리!"
			else "무승부로 끝났습니다", 5)
		local deadline = os.clock() + 5
		while os.clock() < deadline and #everyone > 0 do
			check()
			task.wait(0.1)
		end
		for _, player in table.clone(everyone) do
			sendBack(player)
		end
	end
	Combat.endMatch(match)
end

-- lineup: 팀별 사람 목록. size보다 모자란 자리는 봇이 채웁니다. 시작에 성공하면 true
function Match.start(mode: string, lineup: { { Player } }, size: number, map: string): boolean
	local arena = Arenas.acquire(map)
	if not arena then
		return false
	end
	nextId += 1
	local state = Instance.new("Folder")
	state.Name = tostring(nextId)
	state:SetAttribute("Phase", "Loading")
	state:SetAttribute("Center", arena.center)
	state:SetAttribute("Map", arena.map)
	state.Parent = ReplicatedStorage.Matches
	local teams: { Team } = {}
	local all: { Player } = {}
	for t, players in lineup do
		local solo = size == 1
		teams[t] = {
			players = table.clone(players),
			bots = size - #players,
			name = if not solo then (if t == 1 then "붉은 팀" else "푸른 팀") elseif players[1] then players[1].DisplayName else "연습 봇",
			wins = 0,
		}
		for _, player in players do
			table.insert(all, player)
			left[player] = nil
			player:SetAttribute("MatchTeam", t)
			player:SetAttribute("MatchId", state.Name)
			removeCharacter(player)
		end
	end
	task.spawn(function()
		local ok, err = pcall(run, mode, teams, size, arena, state)
		if not ok then
			warn("대전 정리 오류:", err)
			for _, player in all do
				if player:GetAttribute("MatchId") == state.Name then
					sendBack(player)
				end
			end
		end
		Arenas.release(arena)
		state:Destroy()
	end)
	return true
end

return Match
