-- 봇끼리 싸워 승률을 재는 테스트 (test.project.json으로 만든 파일에서만 실행됨)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
if not Workspace:GetAttribute("BalanceTest") then
	return
end
local Server = script.Parent.Parent.Server
local Config = require(ReplicatedStorage.Shared.Config)
local Combat = require(Server.Combat)
local Bot = require(Server.Bot)
local Arenas = require(Server.Arenas)

local PAIRS, ROUNDS = {}, {}
for i, a in Config.PracticeOrder do
	for j = i + 1, #Config.PracticeOrder do
		table.insert(PAIRS, { a, Config.PracticeOrder[j] })
		table.insert(ROUNDS, 10)
	end
end
local bots = {}
RunService.Heartbeat:Connect(function(dt)
	Combat.step(dt)
	for _, bot in bots do
		bot:update()
	end
end)

local function duel(match, arena, classes, flip)
	local mine = {}
	for i = 1, 2 do
		local model = Bot.createModel(classes[i])
		model.Parent = Workspace
		model:PivotTo(arena.model["Spawn" .. (if flip then 3 - i else i)].CFrame * CFrame.new(0, 3.2, 0))
		mine[i] = Bot.new(Combat.newFighter(match, i, model, classes[i], nil), "Hard")
		table.insert(bots, mine[i])
	end
	match.live = true
	local start = os.clock()
	local a, b = mine[1].f, mine[2].f
	while Combat.isAlive(a) and Combat.isAlive(b) and os.clock() - start < Config.Match.RoundTime do
		RunService.Heartbeat:Wait()
	end
	local ha, hb = math.max(0, a.hum.Health) / a.hum.MaxHealth, math.max(0, b.hum.Health) / b.hum.MaxHealth
	Combat.reset(match)
	for _, bot in mine do
		table.remove(bots, table.find(bots, bot))
		bot.f.model:Destroy()
	end
	return (if ha == hb then 0 elseif ha > hb then 1 else 2), os.clock() - start
end

-- 직업 조합마다 투기장을 하나씩 써서 동시에 진행
for p, classes in PAIRS do
	task.spawn(function()
		local arena, match = Arenas.acquire(), Combat.newMatch({})
		local wins, total = { [0] = 0, 0, 0 }, 0
		for i = 1, ROUNDS[p] do
			local winner, time = duel(match, arena, classes, i % 2 == 0)
			wins[winner] += 1
			total += time
		end
		print(string.format("BALANCE %s %d : %d %s (무승부 %d, 평균 %.1f초)", classes[1], wins[1], wins[2], classes[2], wins[0], total / ROUNDS[p]))
	end)
end
