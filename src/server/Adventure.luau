-- 솔로 모험(RPG) 진행: 챕터별 몬스터 웨이브와 거대 보스전, 직업별 퀘스트 달성, 모험 전용 이동기(F)·각성 적용
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local AdventureConfig = require(ReplicatedStorage.Shared.AdventureConfig)
local Config = require(ReplicatedStorage.Shared.Config)
local Arenas = require(script.Parent.Arenas)
local Bot = require(script.Parent.Bot)
local Combat = require(script.Parent.Combat)
local Lobby = require(script.Parent.Lobby)
local Match = require(script.Parent.Match)
local Profile = require(script.Parent.Profile)

local Adventure = {}
local nextId = 0
local sessions: { [Player]: any } = {}

local BOSS_LOOKS = {
	Warrior = { Hat = "Hat_Horns", Armor = "Armor_Dragon", Weapon = "Warrior_Inferno", Shield = "Shield_Dragon", Aura = "Aura_Fire" },
	Rogue = { Hat = "Hat_Horns", Armor = "Armor_Dragon", Weapon = "Rogue_Raven", Aura = "Aura_Dark" },
	Mage = { Hat = "Hat_Crown", Armor = "Armor_Celestial", Weapon = "Mage_Galaxy", Aura = "Aura_Galaxy" },
	Archer = { Hat = "Hat_Crown", Armor = "Armor_Knight", Weapon = "Archer_Phoenix", Aura = "Aura_Fire" },
}

local function gone(s): boolean
	return s.left or s.player.Parent ~= Players
end

local function clearAll(s)
	Combat.reset(s.match)
	table.clear(s.bots)
	for _, model in s.models do
		model:Destroy()
	end
	table.clear(s.models)
	Match.removeCharacter(s.player)
end

local function spawnHero(s, spot: CFrame?)
	local player = s.player
	local class = Lobby.picks[player] or "Warrior"
	s.class = class
	local info = Profile.adventureInfo(player, class)
	player:LoadCharacterAsync()
	local model = player.Character :: Model
	local root = model:WaitForChild("HumanoidRootPart") :: BasePart
	model:PivotTo(spot or (s.arena.model.Spawn1.CFrame * CFrame.new(0, 3.2, 0)))
	local advOptions = {
		level = info.level,
		move = info.move,
		awake = info.awake,
		onEvent = function(kind: string, target: any)
			if kind == "Kill" then
				Profile.recordAdventure(player, class, "kills", 1)
				Profile.addGold(player, 4)
				if target and target.adventure and target.adventure.boss then
					Profile.recordAdventure(player, class, "bosses", 1)
				end
			elseif (kind == "Block" and class == "Warrior")
				or (kind == "Head" and class == "Archer")
				or (kind == "Back" and class == "Rogue")
				or (kind == "Spell" and class == "Mage") then
				Profile.recordAdventure(player, class, "special", 1)
			end
		end,
	}
	local f = Combat.newFighter(s.match, 1, model, class, player, Profile.look(player, class), advOptions)
	model:SetAttribute("Label", string.format("Lv.%d %s", info.level, player.DisplayName))
	return f
end

local function spawnWaveFoes(s, wave)
	local count = #wave.Foes
	local base = s.arena.model.Spawn2.CFrame
	for i, foe in wave.Foes do
		local model = Bot.createModel(foe.Class)
		if foe.Scale and foe.Scale ~= 1 then
			pcall(model.ScaleTo, model, foe.Scale)
		end
		model.Parent = Workspace
		table.insert(s.models, model)
		local side = (i - (count + 1) / 2) * 8
		local depth = if foe.Boss then -4 else (i % 2) * 6
		model:PivotTo(base * CFrame.new(side, 3.8 * (foe.Scale or 1), depth))
		local look = if foe.Boss then BOSS_LOOKS[foe.Class] else nil
		local f = Combat.newFighter(s.match, 2, model, foe.Class, nil, look, {
			hpMul = foe.HpMul or 1,
			dmgMul = foe.DmgMul or 1,
			boss = foe.Boss == true,
		})
		model:SetAttribute("Label", foe.Name)
		table.insert(s.bots, Bot.new(f))
	end
end

local function aliveEnemies(s): number
	local n = 0
	for _, bot in s.bots do
		if Combat.isAlive(bot.f) then
			n += 1
		end
	end
	return n
end

local function runChapter(s)
	s.retry = false
	local chapter = AdventureConfig.Chapters[s.chapterId]
	local state = s.state
	state:SetAttribute("Chapter", chapter.Id)
	state:SetAttribute("TotalWaves", #chapter.Waves)
	state:SetAttribute("Wave", 1)
	state:SetAttribute("Phase", "Loading")
	state:SetAttribute("Message", chapter.Desc)
	clearAll(s)
	Arenas.setMap(s.arena, chapter.Map)
	state:SetAttribute("Center", s.arena.center)
	state:SetAttribute("Map", s.arena.map)

	local loadEnd = os.clock() + 1.35
	while not gone(s) and not s.retry and os.clock() < loadEnd do
		task.wait(0.05)
	end
	if gone(s) or s.retry then
		return
	end

	local me = spawnHero(s)
	me.root.Anchored = false
	s.fought = true

	for wIndex, wave in chapter.Waves do
		if gone(s) or s.retry then
			return
		end
		state:SetAttribute("Wave", wIndex)
		spawnWaveFoes(s, wave)
		state:SetAttribute("EnemiesLeft", aliveEnemies(s))
		state:SetAttribute("Phase", "Countdown")
		state:SetAttribute("Message", wave.Title)
		state:SetAttribute("EndsAt", Workspace:GetServerTimeNow() + 2)
		local announceEnd = os.clock() + 1.8
		while not gone(s) and not s.retry and os.clock() < announceEnd do
			task.wait(0.05)
		end
		if gone(s) or s.retry then
			return
		end

		s.match.live = true
		state:SetAttribute("Phase", "Fight")
		state:SetAttribute("Message", if wave.Boss then "⚠ 보스 출현! 이동기로 공격을 피하고 처치하세요" else "")
		state:SetAttribute("EndsAt", 0)

		while not gone(s) and not s.retry do
			if not Combat.isAlive(me) then
				s.match.live = false
				s.revive = false
				state:SetAttribute("Phase", "Down")
				state:SetAttribute("Message", "쓰러졌어요! 바로 부활하거나 다시 도전할 수 있어요")
				state:SetAttribute("EndsAt", Workspace:GetServerTimeNow() + Config.PracticeDownTimeout)
				local deadline = os.clock() + Config.PracticeDownTimeout
				while not gone(s) and not s.retry and not s.revive do
					if os.clock() >= deadline then
						s.left = true
						ReplicatedStorage.Remotes.Lobby:FireClient(s.player, "Toast", "오랫동안 움직임이 없어 대기실로 돌아왔어요")
						return
					end
					task.wait(0.05)
				end
				if s.revive and not gone(s) then
					s.revive = false
					local idx = table.find(s.match.fighters, me)
					if idx then
						table.remove(s.match.fighters, idx)
					end
					Match.removeCharacter(s.player)
					me = spawnHero(s, s.arena.model.Spawn1.CFrame * CFrame.new(0, 3.2, 0))
					me.root.Anchored = false
					s.match.live = true
					state:SetAttribute("Phase", "Fight")
					state:SetAttribute("Message", "부활 완료! 전투를 이어갑니다!")
					task.delay(1.8, function()
						if state.Parent and state:GetAttribute("Phase") == "Fight" then
							state:SetAttribute("Message", "")
						end
					end)
				else
					return
				end
			end

			local remain = 0
			for i = #s.bots, 1, -1 do
				local bot = s.bots[i]
				if Combat.isAlive(bot.f) then
					remain += 1
					bot:update()
				end
			end
			state:SetAttribute("EnemiesLeft", remain)
			if remain == 0 then
				break
			end
			RunService.Heartbeat:Wait()
		end

		s.match.live = false
		-- 쓰러진 적 모델을 정리하고 다음 웨이브 전 체력을 일부 회복합니다
		for i = #s.bots, 1, -1 do
			local f = s.bots[i].f
			local k = table.find(s.match.fighters, f)
			if k then
				table.remove(s.match.fighters, k)
			end
			local m = table.find(s.models, f.model)
			if m then
				table.remove(s.models, m)
			end
			f.model:Destroy()
			table.remove(s.bots, i)
		end
		if wIndex < #chapter.Waves and Combat.isAlive(me) then
			me.hum.Health = math.min(me.hum.MaxHealth, me.hum.Health + me.hum.MaxHealth * 0.35)
			state:SetAttribute("Phase", "RoundEnd")
			state:SetAttribute("Message", wIndex .. "웨이브 돌파! 체력을 회복합니다")
			local restEnd = os.clock() + 2.0
			while not gone(s) and not s.retry and os.clock() < restEnd do
				task.wait(0.05)
			end
		end
	end

	if gone(s) or s.retry then
		return
	end
	local first = Profile.clearChapter(s.player, chapter.Id)
	local gold = chapter.Gold + (if first then chapter.FirstBonus else 0)
	Profile.addGold(s.player, gold)
	state:SetAttribute("Gold" .. s.player.UserId, gold)
	state:SetAttribute("Phase", "MatchEnd")
	state:SetAttribute("Message", chapter.Name .. " 클리어!" .. (if first then " (첫 정복 보너스!)" else ""))
	state:SetAttribute("EndsAt", Workspace:GetServerTimeNow() + 4.5)
	local finishEnd = os.clock() + 4.5
	while not gone(s) and not s.retry and os.clock() < finishEnd do
		task.wait(0.1)
	end
	if not s.retry then
		s.left = true
	end
end

function Adventure.start(player: Player, options: any): boolean
	local v = if type(options) == "table" then options else {}
	if type(v.class) == "string" and Config.Classes[v.class] then
		Lobby.picks[player] = v.class
	end
	local chapterId = if type(v.chapter) == "number" and AdventureConfig.Chapters[v.chapter] then v.chapter else 1
	local existing = sessions[player]
	if existing then
		existing.chapterId = chapterId
		existing.retry = true
		return true
	end
	local chapter = AdventureConfig.Chapters[chapterId]
	local arena = Arenas.acquire(chapter.Map)
	if not arena then
		return false
	end
	nextId += 1
	local state = Instance.new("Folder")
	state.Name = "A" .. nextId
	state:SetAttribute("Mode", "Adventure")
	state:SetAttribute("Phase", "Loading")
	state:SetAttribute("Chapter", chapterId)
	state:SetAttribute("Center", arena.center)
	state:SetAttribute("Map", arena.map)
	state.Parent = ReplicatedStorage.Matches

	local s: any = {
		player = player,
		chapterId = chapterId,
		arena = arena,
		state = state,
		match = Combat.newMatch({ player }),
		bots = {},
		models = {},
		left = false,
		retry = false,
		revive = false,
		fought = false,
	}
	sessions[player] = s
	player:SetAttribute("MatchTeam", 1)
	player:SetAttribute("MatchId", state.Name)
	Match.removeCharacter(player)

	task.spawn(function()
		while not gone(s) do
			local ok, err = pcall(runChapter, s)
			if not ok then
				if not gone(s) then
					warn("모험 진행 오류:", err)
				end
				break
			end
		end
		sessions[player] = nil
		clearAll(s)
		Combat.endMatch(s.match)
		Arenas.release(arena)
		Profile.consumeAwakeTrial(player)
		Match.sendBack(player, s.fought)
		state:Destroy()
	end)
	return true
end

function Adventure.revive(player: Player, useGems: boolean): string?
	local s = sessions[player]
	if not s or s.state:GetAttribute("Phase") ~= "Down" then
		return nil
	end
	local ok, problem = Profile.spendRevive(player, useGems)
	if not ok then
		return problem
	end
	s.revive = true
	-- 화면을 바로 닫습니다. 캐릭터를 불러오는 동안 한 번 더 눌러 값을 두 번 내지 않게
	s.state:SetAttribute("Phase", "Revive")
	s.state:SetAttribute("Message", "부활하는 중...")
	return "즉시 부활했습니다!"
end

function Adventure.leave(player: Player)
	local s = sessions[player]
	if s then
		s.left = true
	end
end

return Adventure
