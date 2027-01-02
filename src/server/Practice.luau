-- 혼자 연습: 봇이나 과녁을 상대로 라운드 없이 계속합니다. 직업, 상대, 맵은 언제든 바꿀 수 있습니다
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Target = require(ReplicatedStorage.Shared.Target)
local Arenas = require(script.Parent.Arenas)
local Bot = require(script.Parent.Bot)
local Combat = require(script.Parent.Combat)
local Lobby = require(script.Parent.Lobby)
local Match = require(script.Parent.Match)
local Profile = require(script.Parent.Profile)

local Practice = {}
local rng = Random.new()
local nextId = 0
local sessions: { [Player]: any } = {}
local RANGE = "Range" -- 과녁 연습장 맵

-- 과녁 자리 (연습장 가운데 기준). 시작 위치는 x = -50. Slide: 옆으로 움직이는 폭, Period: 한 번 오가는 시간
local TARGETS = {
	{ At = Vector3.new(-38, 3.2, -14), Size = 5 }, -- 가까이서 베기 좋은 과녁
	{ At = Vector3.new(-38, 3.2, 14), Size = 5 },
	{ At = Vector3.new(-18, 3.2, 0), Size = 5 },
	{ At = Vector3.new(-2, 3.2, -18), Size = 5, Slide = 7, Period = 4 },
	{ At = Vector3.new(2, 9, 17), Size = 5 },
	{ At = Vector3.new(22, 3.2, 0), Size = 5, Slide = 14, Period = 5 },
	{ At = Vector3.new(44, 3.2, -20), Size = 4 },
	{ At = Vector3.new(48, 13, 14), Size = 5, Slide = 10, Period = 6 },
}

local function target(center: Vector3, info): Model
	local model = Instance.new("Model")
	model.Name = "과녁"
	local home = CFrame.lookAt(center + info.At, center + info.At - Vector3.xAxis)
	local function add(name: string, size: Vector3, cf: CFrame, color: Color3): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide = info.Slide == nil -- 움직이는 과녁이 사람을 밀지 않게
		part.CanTouch = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = color
		part.Size = size
		part.CFrame = cf
		part.Parent = model
		return part
	end
	local root = add("HumanoidRootPart", Vector3.new(1, 1, 0.3), home, Color3.new(1, 1, 1))
	root.Transparency = 1
	root.CanCollide, root.CanQuery = false, false
	model.PrimaryPart = root
	-- 겹친 원판. 가운데 금색은 머리와 똑같이 판정합니다
	local red, white, gold = Color3.fromRGB(230, 60, 65), Color3.fromRGB(245, 245, 248), Color3.fromRGB(255, 205, 70)
	for i, ring in { { "Board", 1, red }, { "Ring", 0.74, white }, { "Ring", 0.5, red }, { "Head", 0.25, gold } } do
		local disc = add(ring[1], Vector3.new(0.3 + i * 0.1, info.Size * ring[2], info.Size * ring[2]), home * CFrame.Angles(0, math.rad(90), 0), ring[3])
		disc.Shape = Enum.PartType.Cylinder
	end
	local height = math.max(0.5, info.At.Y - info.Size / 2)
	add("Pole", Vector3.new(0.5, height, 0.5), home * CFrame.new(0, -info.Size / 2 - height / 2, 0), Color3.fromRGB(45, 48, 58))
	add("Foot", Vector3.new(3, 0.3, 2), home * CFrame.new(0, 0.15 - info.At.Y, 0), Color3.fromRGB(45, 48, 58))
	model:SetAttribute("Target", true)
	if info.Slide then
		model:SetAttribute("Home", home)
		model:SetAttribute("Slide", info.Slide)
		model:SetAttribute("Period", info.Period)
		CollectionService:AddTag(model, Target.TAG)
	end
	model.Parent = Workspace
	return model
end

---------------------------------------------------------------- 고른 것
-- 화면에서 보낸 값은 아는 것만 받아들입니다
local function read(player: Player, value: any)
	local v = if type(value) == "table" then value else {}
	local function known(id: any): string?
		return if type(id) == "string" and Config.Classes[id] then id else nil
	end
	local class = known(v.class)
	if class and not Config.Classes[class].Soon then
		Lobby.picks[player] = class -- 공개 예정 직업은 연습에서만 쓰고, 대결과 모험에 쓰일 직업은 바꾸지 않습니다
	end
	return {
		class = class,
		target = v.foe == "Target",
		foeClass = known(v.foeClass),
		level = if type(v.level) == "string" and Config.Bots[v.level] then v.level else "Easy",
		map = if type(v.map) == "string" and table.find(Config.MapOrder, v.map) then v.map else nil,
	}
end

local function mapFor(s): string
	if s.options.target then
		return RANGE
	elseif s.options.map then
		return s.options.map
	elseif s.arena and s.randomMap then
		return s.arena.map -- 무작위로 고른 맵은 직업을 바꿔도 그대로
	end
	return Config.MapOrder[rng:NextInteger(1, #Config.MapOrder)]
end

local function enter(s): boolean
	local map = mapFor(s)
	s.randomMap = not s.options.target and s.options.map == nil
	if s.arena and s.arena.map == map then
		return true
	end
	if s.arena then
		Arenas.release(s.arena)
	end
	s.arena = Arenas.acquire(map)
	if s.arena then
		s.state:SetAttribute("Center", s.arena.center)
		s.state:SetAttribute("Map", s.arena.map)
	end
	return s.arena ~= nil
end

---------------------------------------------------------------- 진행
local function gone(s): boolean
	return s.left or s.player.Parent ~= Players
end

local function clear(s)
	Combat.reset(s.match)
	s.bot = nil
	for _, model in s.models do
		model:Destroy()
	end
	table.clear(s.models)
	Match.removeCharacter(s.player)
end

local function spawnPlayer(s)
	local class = s.options.class or Lobby.picks[s.player] or "Warrior"
	s.player:LoadCharacterAsync()
	local model = s.player.Character :: Model
	local root = model:WaitForChild("HumanoidRootPart") :: BasePart
	model:PivotTo(s.arena.model.Spawn1.CFrame * CFrame.new(0, 3.2, 0))
	root.Anchored = true -- 상대가 나올 때까지 고정
	local f = Combat.newFighter(s.match, 1, model, class, s.player, Profile.look(s.player, class))
	local move, awake = Profile.skills(s.player, class)
	Combat.learn(f, move, awake, true) -- 대결과 같은 세기로 미리 써 봅니다
	model:SetAttribute("Label", s.player.DisplayName)
	return f
end

local function spawnBot(s, me)
	local class = s.options.foeClass or Config.PracticeOrder[rng:NextInteger(1, #Config.PracticeOrder)]
	local model = Bot.createModel(class)
	table.insert(s.models, model)
	model.Parent = Workspace
	-- 내게서 먼 쪽에서 나옵니다
	local a, b = s.arena.model.Spawn1.CFrame, s.arena.model.Spawn2.CFrame
	local from = me.root.Position
	model:PivotTo((if (a.Position - from).Magnitude > (b.Position - from).Magnitude then a else b) * CFrame.new(0, 3.2, 0))
	local f = Combat.newFighter(s.match, 2, model, class)
	model:SetAttribute("Label", Config.Bots[s.options.level].Name)
	s.bot = Bot.new(f, s.options.level)
end

local function removeBot(s)
	local f = s.bot.f
	s.bot = nil
	local i = table.find(s.match.fighters, f)
	if i then
		table.remove(s.match.fighters, i)
	end
	i = table.find(s.models, f.model)
	if i then
		table.remove(s.models, i)
	end
	f.model:Destroy()
end

local function count(s, name: string)
	s.state:SetAttribute(name, s.state:GetAttribute(name) + 1)
end

-- 한 판: 쓰러지거나, 무언가를 바꾸거나, 나갈 때까지
local function play(s)
	local firstLoad = not s.loadedOnce
	s.loadedOnce = true
	s.change = false
	s.state:SetAttribute("Phase", "Loading") -- 고르는 화면을 바로 닫고 TIP 로딩 화면을 보여 줍니다
	clear(s)
	local prevMap = s.arena and s.arena.map
	if not enter(s) then
		error("빈 투기장이 없음")
	end
	s.state:SetAttribute("Foe", if s.options.target then "Target" else "Bot")
	if firstLoad or prevMap ~= s.arena.map then
		local waitEnd = os.clock() + 1.15
		while not gone(s) and not s.change and os.clock() < waitEnd do
			task.wait(0.05)
		end
		if gone(s) or s.change then
			return
		end
	end
	local me = spawnPlayer(s)
	if s.options.target then
		for _, info in TARGETS do
			local model = target(s.arena.center, info)
			table.insert(s.models, model)
			Combat.newTarget(s.match, 2, model)
		end
	else
		spawnBot(s, me)
	end
	me.root.Anchored = false
	s.foughtAt = s.foughtAt or os.clock()
	s.match.live = true
	s.state:SetAttribute("Phase", "Fight")
	local nextBotAt: number? = nil
	while not gone(s) and not s.change do
		if not Combat.isAlive(me) then
			-- 쓰러짐: 화면에서 무엇으로 다시 할지 고를 때까지 기다리되, 오래 방치하면 투기장을 비웁니다
			s.match.live = false
			count(s, "Deaths")
			s.state:SetAttribute("Phase", "Down")
			s.state:SetAttribute("EndsAt", Workspace:GetServerTimeNow() + Config.PracticeDownTimeout)
			local idleDeadline = os.clock() + Config.PracticeDownTimeout
			while not gone(s) and not s.change do
				if os.clock() >= idleDeadline then
					s.left = true
					ReplicatedStorage.Remotes.Lobby:FireClient(s.player, "Toast", "오랫동안 움직임이 없어 대기실로 돌아왔어요")
					return
				end
				task.wait(0.05)
			end
			return
		end
		if s.options.target then
			local t = Workspace:GetServerTimeNow()
			for _, model in s.models do
				Target.place(model, t)
			end
		elseif nextBotAt then
			if os.clock() >= nextBotAt then
				nextBotAt = nil
				if s.bot then
					removeBot(s)
				end
				spawnBot(s, me)
			end
		elseif s.bot and Combat.isAlive(s.bot.f) then
			s.bot:update()
		else
			count(s, "Kills")
			Profile.addGold(s.player, Config.Economy.Practice[s.options.level])
			me.hum.Health = me.hum.MaxHealth -- 다음 봇과 싸울 수 있게 회복
			nextBotAt = os.clock() + 1.5
		end
		RunService.Heartbeat:Wait()
	end
end

---------------------------------------------------------------- 바깥에서 부르는 함수
function Practice.start(player: Player, value: any): boolean
	nextId += 1
	local state = Instance.new("Folder")
	state.Name = "P" .. nextId
	local s: any = { player = player, options = read(player, value), state = state, models = {}, left = false }
	if not enter(s) then
		state:Destroy()
		return false
	end
	state:SetAttribute("Mode", "Practice")
	state:SetAttribute("Phase", "Loading")
	state:SetAttribute("Kills", 0)
	state:SetAttribute("Deaths", 0)
	state.Parent = ReplicatedStorage.Matches
	s.match = Combat.newMatch({ player })
	s.match.redress = true -- 싸우는 중에도 옷장에서 바로 갈아입습니다
	sessions[player] = s
	player:SetAttribute("MatchTeam", 1)
	player:SetAttribute("MatchId", state.Name)
	task.spawn(function()
		while not gone(s) do
			local ok, err = pcall(play, s)
			if not ok then
				if not gone(s) then
					warn("연습 진행 오류:", err)
				end
				break
			end
		end
		sessions[player] = nil
		clear(s)
		Combat.endMatch(s.match)
		if s.arena then
			Arenas.release(s.arena)
		end
		local usedTrial = (state:GetAttribute("Kills") or 0) > 0
			or (state:GetAttribute("Deaths") or 0) > 0
			or (s.foughtAt and os.clock() - s.foughtAt > 12)
		Match.sendBack(player, usedTrial == true)
		state:Destroy()
	end)
	return true
end

-- 연습 중이면 고른 것을 바로 적용하고 true
function Practice.change(player: Player, value: any): boolean
	local s = sessions[player]
	if not s then
		return false
	end
	s.options = read(player, value)
	s.change = true
	return true
end

function Practice.leave(player: Player)
	local s = sessions[player]
	if s then
		s.left = true
	end
end

return Practice
