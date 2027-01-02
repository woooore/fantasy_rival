-- 시작점: 접속 처리, PVP 대기열, 솔로 모험, 플레이어 요청 처리
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

if Workspace:GetAttribute("BalanceTest") then
	return -- 봇끼리 싸우는 밸런스 테스트 중
end

local Config = require(ReplicatedStorage.Shared.Config)
local Adventure = require(script.Parent.Adventure)
local Combat = require(script.Parent.Combat)
local Lobby = require(script.Parent.Lobby)
local Match = require(script.Parent.Match)
local Party = require(script.Parent.Party)
local Practice = require(script.Parent.Practice)
local Profile = require(script.Parent.Profile)
local Queue = require(script.Parent.Queue)
local Remotes = ReplicatedStorage.Remotes

Players.CharacterAutoLoads = false
Lobby.setup()
Profile.changed = Lobby.showWeapon

local function toast(player: Player, text: string?)
	if text then
		Remotes.Lobby:FireClient(player, "Toast", text)
	end
end

local function busy(player: Player): boolean
	return player:GetAttribute("MatchId") ~= nil or Lobby.spawning[player] == true
end

-- 화면에서 보내는 요청들
local actions = {}

function actions.Pick(player: Player, class: any)
	if type(class) == "string" and table.find(Config.Order, class) and not Config.isSoon(class) and Lobby.picks[player] ~= class then
		Lobby.picks[player] = class
		Lobby.showWeapon(player)
	end
end

function actions.VoteMap(player: Player, map: any)
	Match.vote(player, map)
end

function actions.Queue(player: Player, size: any)
	toast(player, Queue.join(player, size))
end

function actions.CancelQueue(player: Player)
	Queue.leave(player)
end

function actions.FillBots(player: Player)
	toast(player, Queue.fill(player))
end

-- 연습 시작. 이미 연습 중이면 고른 것으로 바로 바꿉니다
function actions.Practice(player: Player, options: any)
	if Practice.change(player, options) or busy(player) then
		return
	end
	Queue.leave(player)
	if not Practice.start(player, options) then
		toast(player, "빈 투기장이 없어요. 잠시 후 다시 해 주세요")
	end
end

-- 솔로 모험 시작. 모험 중이면 고른 직업으로 바꾸고 마을 광장으로 돌아갑니다
function actions.Adventure(player: Player, options: any)
	local currentId = player:GetAttribute("MatchId")
	if Lobby.spawning[player] or (currentId and tostring(currentId):sub(1, 1) ~= "A") then
		return
	end
	Queue.leave(player)
	if not Adventure.start(player, options) then
		toast(player, "빈 투기장이 없어요. 잠시 후 다시 해 주세요")
	end
end

function actions.AdventureRevive(player: Player, how: any)
	toast(player, Adventure.revive(player, how))
end

-- 대화 마지막 줄의 단추: 퀘스트 맡기 또는 보상 받기
function actions.TalkAnswer(player: Player)
	Adventure.answer(player)
end

function actions.AwakeTrial(player: Player)
	local _, text = Profile.toggleAwakeTrial(player)
	toast(player, text)
end

function actions.BuyAwake(player: Player, class: any)
	local _, text = Profile.buyInstantAwake(player, class)
	toast(player, text)
end

function actions.Trial(player: Player, itemId: any)
	local ok, text, itemClass = Profile.startTrial(player, itemId, Lobby.picks[player])
	if ok and itemClass and not Config.isSoon(itemClass) then
		Lobby.picks[player] = itemClass
		Lobby.showWeapon(player)
	end
	toast(player, text)
end

function actions.Leave(player: Player)
	Match.leave(player)
	Practice.leave(player)
	Adventure.leave(player)
end

function actions.Invite(player: Player, userId: any)
	toast(player, Party.invite(player, userId))
end

-- 파티원끼리 겨루기: 편 바꾸기, 편 섞기, 시작
function actions.SwitchSide(player: Player, userId: any)
	Party.switch(player, userId)
end

function actions.ShuffleSides(player: Player)
	Party.shuffle(player)
end

function actions.Versus(player: Player, atLeast: any)
	toast(player, Queue.versus(player, atLeast))
end

function actions.JoinParty(player: Player, leaderId: any)
	Queue.leave(player)
	local leader = type(leaderId) == "number" and Players:GetPlayerByUserId(leaderId)
	if leader then
		Queue.leave(leader)
	end
	toast(player, Party.join(player, leaderId))
end

function actions.LeaveParty(player: Player)
	Queue.leave(player)
	Party.leave(player)
end

function actions.Buy(player: Player, id: any)
	local ok, text = Profile.buy(player, id)
	toast(player, text)
	if ok then
		Lobby.showWeapon(player)
	end
end

-- 오늘의 특가로 사기
function actions.BuyDeal(player: Player, id: any)
	local ok, text = Profile.buyDeal(player, id)
	toast(player, text)
	if ok then
		Lobby.showWeapon(player)
	end
end

-- 갈아입은 옷을 바로 보여 줍니다. 대결에서는 싸우는 도중에 모습이 바뀌지 않고 다음에 나올 때 입고 나옵니다
local function dress(player: Player)
	if not player:GetAttribute("MatchId") then
		Lobby.showWeapon(player)
		return
	end
	local f = Combat.fighterOf(player)
	if f and f.match.redress and Combat.isAlive(f) then
		Combat.dress(f, Profile.look(player, f.class))
	end
end

function actions.Equip(player: Player, id: any)
	local ok, text = Profile.equip(player, id)
	toast(player, text)
	if ok then
		dress(player)
	end
end

function actions.Undress(player: Player)
	Profile.undress(player)
	dress(player)
end

function actions.Gift(player: Player)
	local _, text = Profile.gift(player)
	toast(player, text)
end

function actions.Draw(player: Player, kind: any)
	local problem, results = Profile.draw(player, kind)
	toast(player, problem)
	if results then
		Remotes.Lobby:FireClient(player, "Drawn", results)
	end
end

function actions.Spin(player: Player)
	local problem, result = Profile.spin(player)
	toast(player, problem)
	if result then
		Remotes.Lobby:FireClient(player, "Spun", result)
	end
end

function actions.Gems(player: Player, id: any)
	toast(player, Profile.buyGems(player, id))
end

-- 액션별로 과도한 연타만 막아 서로 다른 버튼 클릭이 씹히지 않게 합니다
local INSTANT = { Pick = true, VoteMap = true, Equip = true, Trial = true }
local lastAction: { [Player]: { [string]: number } } = {}
Remotes.Lobby.OnServerEvent:Connect(function(player, name, value)
	local action = type(name) == "string" and actions[name]
	if not action then
		return
	end
	if not INSTANT[name] then
		local perPlayer = lastAction[player]
		if not perPlayer then
			perPlayer = {}
			lastAction[player] = perPlayer
		end
		if os.clock() - (perPlayer[name] or 0) < 0.12 then
			return
		end
		perPlayer[name] = os.clock()
	end
	action(player, value)
end)

Remotes.Action.OnServerEvent:Connect(function(player, slot, down, aim)
	if type(slot) ~= "string" or type(down) ~= "boolean" or typeof(aim) ~= "Vector3" then
		return
	end
	if aim ~= aim or aim.Magnitude > 20000 then
		return
	end
	local f = Combat.fighterOf(player)
	if f and slot == "Aim" then
		f.aim = aim
	elseif f then
		Combat.input(f, slot, down, aim)
	end
end)

-- 친구의 로블록스 초대장으로 들어왔으면 그 친구 파티에 넣습니다.
-- 초대장 내용은 꾸며낼 수 있어서 진짜 친구인지 확인합니다. 내용은 몇 초 늦게 올 수 있습니다
local function joinInviter(player: Player)
	for _ = 1, 10 do
		if player.Parent ~= Players then
			return
		end
		local data = player:GetJoinData().LaunchData
		if type(data) == "string" and data ~= "" then
			local id = tonumber(string.match(data, "^party:(%d+)$"))
			if not id or id == player.UserId then
				return
			end
			local ok, friend = pcall(player.IsFriendsWithAsync, player, id)
			local inviter = Players:GetPlayerByUserId(id)
			if not ok or not friend or player.Parent ~= Players then
				return
			elseif not inviter then
				toast(player, "초대한 친구가 이 서버에 없어요")
				return
			end
			for _, member in Party.members(inviter) do
				Queue.leave(member)
			end
			Queue.leave(player)
			toast(player, Party.arrive(player, inviter))
			if player:GetAttribute("PartyLeader") and player:GetAttribute("PartyLeader") == inviter:GetAttribute("PartyLeader") then
				toast(inviter, player.DisplayName .. "님이 파티에 들어왔어요")
			end
			return
		end
		task.wait(1)
	end
end

local function join(player: Player)
	Profile.load(player)
	Lobby.spawn(player)
	task.spawn(joinInviter, player)
end
Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end
Players.PlayerRemoving:Connect(function(player)
	Queue.leave(player)
	Adventure.leave(player)
	Practice.leave(player)
	Party.forget(player)
	Lobby.picks[player] = nil
	lastAction[player] = nil
	Profile.release(player)
end)

RunService.Heartbeat:Connect(function(dt)
	Lobby.step()
	Combat.step(dt)
	Match.step()
end)

-- 공개 시각이 되면 서버에 있는 모두에게 알립니다
for _, id in Config.Order do
	if Config.isSoon(id) then
		task.spawn(function()
			while Config.isSoon(id) do
				task.wait(math.min(10, Config.opensIn(id) + 0.1))
			end
			for _, player in Players:GetPlayers() do
				toast(player, "🏴‍☠️ 새 직업 " .. Config.Classes[id].Name .. " 공개! 이제 대결과 모험에서도 고를 수 있어요")
			end
		end)
	end
end

while true do
	task.wait(0.3)
	Queue.step()
end
