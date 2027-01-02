-- 솔로 모험 진행: 마을 사람과 대화하고, 퀘스트를 맡고, 사냥하거나 물건을 찾아 돌아오면 이야기가 이어집니다
-- 이야기와 수치는 AdventureConfig.luau, 자리는 village.json(tools/village.py), 몬스터 움직임은 Creatures.luau
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local AdventureConfig = require(ReplicatedStorage.Shared.AdventureConfig)
local Config = require(ReplicatedStorage.Shared.Config)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local Arenas = require(script.Parent.Arenas)
local Bot = require(script.Parent.Bot)
local Combat = require(script.Parent.Combat)
local Creatures = require(script.Parent.Creatures)
local Lobby = require(script.Parent.Lobby)
local Match = require(script.Parent.Match)
local Profile = require(script.Parent.Profile)
local MAP = require(script.Parent.village) :: any
local Remotes = ReplicatedStorage.Remotes

local Adventure = {}
local rng = Random.new()
local nextId = 0
local sessions: { [Player]: any } = {}
local TALK_KEY = Enum.KeyCode.R
local YELLOW, GREY = Color3.fromRGB(255, 215, 90), Color3.fromRGB(200, 200, 205)

local function gone(s): boolean
	return s.left or s.player.Parent ~= Players
end

local function toast(s, message: string)
	Remotes.Lobby:FireClient(s.player, "Toast", message)
end

-- village.json의 자리를 이 투기장의 위치로 바꿉니다
local function world(s, at): Vector3
	return s.arena.center + Vector3.new(at[1], at[2], at[3])
end

-- 그 자리의 실제 바닥. 지형 높이가 계산과 조금 달라도 묻히거나 뜨지 않게 합니다
local function onGround(s, at): Vector3
	local position = world(s, at)
	local hit = Workspace:Raycast(position + Vector3.new(0, 5, 0), Vector3.new(0, -20, 0), Combat.mapParams)
	return if hit then hit.Position else position
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

---------------------------------------------------------------- 지금 퀘스트
-- 퀘스트와 진행 기록. 다음 이야기가 아직 없으면 촌장의 부탁이 계속 나옵니다
local function current(s)
	local story = Profile.story(s.player, s.class) or s.blank
	local quest = AdventureConfig.Classes[s.class].Quests[story.step]
	if quest then
		return quest, story
	end
	if not s.errand then
		local info = AdventureConfig.Errands[rng:NextInteger(1, #AdventureConfig.Errands)]
		s.errand = {
			Title = info.Title, Npc = "Elder", Gold = AdventureConfig.ErrandGold, Say = { info.Say }, Done = { "고맙네! 자네 덕분에 마을이 평화롭구먼." },
			Goals = { { Kind = "Kill", Of = info.Of, Need = info.Need, Text = info.Text } },
		}
		s.errandState = { active = false, have = {} }
	end
	return s.errand, s.errandState
end

-- 아직 못 끝낸 첫 목표의 번호. 다 했으면 nil
local function unfinished(quest, record): number?
	for i, goal in quest.Goals do
		if (record.have[i] or 0) < goal.Need then
			return i
		end
	end
	return nil
end

-- 그 물건이나 적이 지금 몇 개 더 필요한지
local function needed(s, kind: string, of: string): number
	local quest, record = current(s)
	if record.active then
		for i, goal in quest.Goals do
			if goal.Kind == kind and goal.Of == of then
				return goal.Need - (record.have[i] or 0)
			end
		end
	end
	return 0
end

---------------------------------------------------------------- 마을 사람
local templates: { [string]: Model } = {}
local function villager(id: string): Model
	if not templates[id] then
		local info = AdventureConfig.Npcs[id]
		local body = Instance.new("HumanoidDescription")
		local skin = Color3.fromRGB(230, 190, 160)
		body.HeadColor, body.LeftArmColor, body.RightArmColor = skin, info.Color, info.Color
		body.TorsoColor, body.LeftLegColor, body.RightLegColor = info.Color, info.Color:Lerp(Color3.new(), 0.45), info.Color:Lerp(Color3.new(), 0.45)
		local model = Players:CreateHumanoidModelFromDescriptionAsync(body, Enum.HumanoidRigType.R15)
		model.Name = info.Name
		local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		if info.Class then
			Cosmetics.apply(model, info.Class, info.Look)
		end
		templates[id] = model
	end
	return templates[id]:Clone()
end

local function billboard(adornee: BasePart, height: number, size: UDim2, words: string, textSize: number, color: Color3): TextLabel
	local board = Instance.new("BillboardGui")
	board.Adornee = adornee
	board.Size = size
	board.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	board.MaxDistance = 90
	board.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextSize = textSize
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.3
	label.Text = words
	label.Parent = board
	board.Parent = adornee
	return label
end

local function prompt(parent: BasePart, action: string, object: string, onPress: (Player) -> ())
	local item = Instance.new("ProximityPrompt")
	item.ActionText, item.ObjectText = action, object
	item.KeyboardKeyCode = TALK_KEY
	item.MaxActivationDistance = 11
	item.RequiresLineOfSight = false
	item.Parent = parent
	item.Triggered:Connect(onPress)
end

local talk -- 아래에서 정합니다

local function placeVillagers(s)
	for id, at in MAP.npcs do
		local info = AdventureConfig.Npcs[id]
		local model = villager(id)
		if gone(s) then
			model:Destroy()
			return
		end
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
		root.Anchored = true
		model.PrimaryPart = root -- 자리를 정할 때 머리가 아니라 몸통을 기준으로
		local foot = model:FindFirstChild("LeftFoot") :: BasePart?
		local height = if foot then root.Position.Y - foot.Position.Y + foot.Size.Y / 2 else 3
		local position = onGround(s, at) + Vector3.new(0, math.clamp(height, 2, 4), 0)
		model:PivotTo(CFrame.lookAt(position, position + Vector3.new(at[4], 0, at[5])))
		model.Parent = s.folder
		billboard(root, 4.2, UDim2.fromOffset(200, 40), info.Name .. "\n" .. info.Role, 15, Color3.new(1, 1, 1))
		s.npcs[id] = { model = model, position = position, mark = billboard(root, 6, UDim2.fromOffset(60, 60), "", 46, YELLOW) }
		prompt(root, "말 걸기", info.Name, function(player)
			if player == s.player then
				talk(s, id)
			end
		end)
	end
end

-- 세워 놓은 뒤에 실제 발바닥과 바닥을 재서, 묻히거나 떠 있으면 딱 맞게 옮깁니다
local function plantVillagers(s, slack: number)
	for _, npc in s.npcs do
		local foot = math.huge
		for _, name in { "LeftFoot", "RightFoot" } do
			local part = npc.model:FindFirstChild(name)
			if part then
				foot = math.min(foot, part.Position.Y - part.Size.Y / 2)
			end
		end
		local at = npc.position
		local hit = Workspace:Raycast(at + Vector3.new(0, 5, 0), Vector3.new(0, -20, 0), Combat.mapParams)
		if hit and foot < math.huge then
			local gap = hit.Position.Y - foot
			if math.abs(gap) > slack and math.abs(gap) < 6 then
				npc.model:PivotTo(npc.model:GetPivot() + Vector3.new(0, gap, 0))
				npc.position += Vector3.new(0, gap, 0)
			end
		end
	end
end

-- 길가 표지판에 이름을 씁니다
local function writeSigns(s)
	for id, place in MAP.places do
		local part = s.arena.model:FindFirstChild("PlaceSign_" .. id)
		if part and not part:FindFirstChildOfClass("SurfaceGui") then
			for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
				local gui = Instance.new("SurfaceGui")
				gui.Face = face
				gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				gui.PixelsPerStud = 40
				local label = Instance.new("TextLabel")
				label.BackgroundTransparency = 1
				label.Size = UDim2.fromScale(1, 1)
				label.Font = Enum.Font.GothamBlack
				label.TextSize = 54
				label.TextColor3 = Color3.fromRGB(255, 244, 214)
				label.Text = place.name
				label.Parent = gui
				gui.Parent = part
			end
		end
	end
end

---------------------------------------------------------------- 줍는 물건
local refresh -- 아래에서 정합니다

local function clearPicks(s)
	for _, pick in s.picks do
		pick.part:Destroy()
	end
	table.clear(s.picks)
end

local function placePicks(s, goal, count: number)
	local info = AdventureConfig.Items[goal.Of]
	local spots = table.clone(MAP.picks[goal.At])
	for _ = 1, math.min(count, #spots) do
		local at = table.remove(spots, rng:NextInteger(1, #spots))
		local part = Instance.new("Part")
		part.Name = info.Name
		part.Size = info.Size
		part.Color = info.Color
		part.Material = Enum.Material.Neon
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.CFrame = CFrame.new((if goal.At == "Lake" then world(s, at) else onGround(s, at)) + Vector3.new(0, info.Size.Y / 2 + 0.8, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0.15)
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkle.Color = ColorSequence.new(info.Color)
		sparkle.Rate = 7
		sparkle.Lifetime = NumberRange.new(0.8, 1.4)
		sparkle.Speed = NumberRange.new(1, 3)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Size = NumberSequence.new(0.5, 0)
		sparkle.Parent = part
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = info.Color, 12, 1.5
		light.Parent = part
		part.Parent = s.folder
		local pick = { part = part, of = goal.Of }
		table.insert(s.picks, pick)
		prompt(part, "줍기", info.Name, function(player)
			local i = table.find(s.picks, pick)
			if player == s.player and i and s.match.live then
				table.remove(s.picks, i)
				part:Destroy()
				s.progress("Pick", goal.Of)
			end
		end)
	end
end

---------------------------------------------------------------- 플레이어
local function spawnHero(s, position: Vector3, facing: Vector3?)
	local player = s.player
	local info = Profile.adventureInfo(player, s.class)
	player:LoadCharacterAsync()
	local model = player.Character :: Model
	model:WaitForChild("HumanoidRootPart")
	model:PivotTo(CFrame.lookAt(position, position + (facing or Vector3.new(0, 0, -1))))
	local me = Combat.newFighter(s.match, 1, model, s.class, player, Profile.look(player, s.class), {
		onEvent = function(kind: string, target, weapon: string)
			if kind == "Kill" then
				s.killed(target, weapon)
			else
				s.progress("Event", kind, weapon)
			end
		end,
	})
	Combat.setLevel(me, info.level)
	Combat.learn(me, info.move, info.awake)
	me.safeUntil = Workspace:GetServerTimeNow() + 2
	model:SetAttribute("Label", player.DisplayName)
	s.me, s.level = me, info.level
	s.lastHealth, s.hurtAt = me.hum.Health, 0
end

local function homeSpot(s): Vector3
	return s.arena.model.Spawn1.Position + Vector3.new(0, 3.2, 0)
end

-- 되살아나거나 직업을 바꿀 때 캐릭터를 새로 만듭니다
local function swapHero(s, position: Vector3)
	if s.me then
		Combat.remove(s.me)
		s.me = nil
	end
	Match.removeCharacter(s.player)
	spawnHero(s, position)
end

local function addExp(s, amount: number)
	local story = Profile.story(s.player, s.class)
	if not story then
		return
	end
	story.exp = math.min(story.exp + amount, AdventureConfig.MaxExp)
	local level = AdventureConfig.levelOf(story.exp)
	s.state:SetAttribute("Level", level)
	if s.me and level > s.level and Combat.isAlive(s.me) then
		s.level = level
		Combat.setLevel(s.me, level)
		s.lastHealth = s.me.hum.Health
		toast(s, "레벨 업! Lv." .. level .. "  체력과 공격력이 올랐어요")
	end
end

-- 쓰러뜨렸거나, 주웠거나, 막았거나, 말을 걸었을 때 퀘스트에 반영합니다
local function progress(s, kind: string, of: string, weapon: string?)
	local quest, record = current(s)
	if not record.active then
		return
	end
	for i, goal in quest.Goals do
		local have = record.have[i] or 0
		if goal.Kind == kind and goal.Of == of and have < goal.Need
			and (not goal.With or (weapon and table.find(goal.With, weapon))) then
			record.have[i] = have + 1
			if not unfinished(quest, record) then
				toast(s, "다 했어요! " .. AdventureConfig.Npcs[quest.Back or quest.Npc].Name .. "에게 돌아가세요")
			end
			Profile.storyChanged(s.player)
			refresh(s)
			return
		end
	end
end

local function killed(s, target, weapon: string)
	local info = AdventureConfig.Creatures[target.kind] or AdventureConfig.Foes[target.kind]
	if info then
		addExp(s, info.Exp)
		Profile.addGold(s.player, info.Exp)
		progress(s, "Kill", target.kind, weapon)
	end
end

---------------------------------------------------------------- 대화
-- 화면에 대화를 보냅니다. act가 있으면 마지막 줄에서 그 단추를 누를 수 있습니다
local function say(s, id: string, lines: { string }, act: string?, button: string?, title: string?)
	s.offer = act
	local info = AdventureConfig.Npcs[id]
	Remotes.Lobby:FireClient(s.player, "Talk", { name = info.Name, role = info.Role, lines = lines, act = act, button = button, title = title })
end

function talk(s, id: string)
	if not s.me or not Combat.isAlive(s.me) then
		return
	end
	local info = AdventureConfig.Npcs[id]
	local quest, record = current(s)
	if info.Heals then
		s.me.hum.Health = s.me.hum.MaxHealth
	end
	if not record.active then
		if quest.Npc == id then
			say(s, id, quest.Say, "Accept", "맡을게요!", quest.Title)
			return
		end
	else
		local i = unfinished(quest, record)
		local goal = i and quest.Goals[i]
		if not goal then
			if (quest.Back or quest.Npc) == id then
				say(s, id, quest.Done, "Finish", "보상 받기  +" .. quest.Gold .. "골드", quest.Title)
				return
			end
		elseif goal.Kind == "Talk" and goal.Of == id then
			say(s, id, goal.Say, nil, nil, quest.Title)
			progress(s, "Talk", id)
			return
		elseif quest.Npc == id then
			local left = goal.Need - (record.have[i] or 0)
			say(s, id, { "아직 남은 일이 있어요. " .. goal.Text .. " (" .. left .. "번 남음)" })
			return
		end
	end
	say(s, id, info.Idle)
end

function Adventure.answer(player: Player)
	local s = sessions[player]
	local offer = s and s.offer
	if not s or not offer or not s.me or not Combat.isAlive(s.me) then
		return
	end
	s.offer = nil
	local quest, record = current(s)
	if offer == "Accept" and not record.active then
		record.active, record.have = true, {}
		for i in quest.Goals do
			record.have[i] = 0
		end
		clearPicks(s)
		Profile.storyChanged(player)
		toast(s, "퀘스트 시작: " .. quest.Title)
	elseif offer == "Finish" and record.active and not unfinished(quest, record) then
		local gift: number? = nil
		if record == s.errandState then
			s.errand, s.errandState = nil, nil
			Profile.addGold(player, quest.Gold)
		else
			gift = Profile.finishQuest(player, s.class, quest)
		end
		addExp(s, AdventureConfig.QuestExp)
		Profile.storyChanged(player)
		local position = s.me.root.Position
		Remotes.Fx:FireClient(player, "Finisher", position, if quest.Job or quest.Final then "Finisher_Firework" else "Finisher_Coin")
		if quest.Job then
			local info = Profile.adventureInfo(player, s.class)
			Combat.learn(s.me, info.move, info.awake)
			local cfg = AdventureConfig.Classes[s.class]
			s.announce("전직! " .. cfg.Jobs[quest.Job], 5)
			toast(s, "대결에서도 쓸 새 기술을 배웠어요: " .. (if quest.Job == 1 then cfg.Move.Name .. " (F)" else cfg.Awake.Name))
		elseif quest.Final then
			s.announce("1장 끝! 다음 이야기는 준비 중이에요", 6)
			toast(s, "명예 오라 '모험 정복자의 빛'을 받았어요. 옷장에서 입을 수 있어요")
		else
			toast(s, "퀘스트 완료! +" .. quest.Gold .. "골드")
		end
		if gift then
			s.announce("첫 퀘스트 선물: 보석 " .. gift .. "개!", 6)
		end
	end
	refresh(s)
end

---------------------------------------------------------------- 화면에 보낼 것과 길 안내
-- 다음에 갈 곳의 이름과 위치
local function guide(s, quest, record): (string, Vector3)
	local function npc(id: string)
		return AdventureConfig.Npcs[id].Name, world(s, MAP.npcs[id])
	end
	local function place(id: string)
		return MAP.places[id].name, world(s, MAP.places[id].at)
	end
	if not record.active then
		return npc(quest.Npc)
	end
	local i = unfinished(quest, record)
	local goal = i and quest.Goals[i]
	if not goal then
		return npc(quest.Back or quest.Npc)
	elseif goal.Kind == "Talk" then
		return npc(goal.Of)
	elseif goal.Kind == "Pick" then
		local best, bestDistance = nil, math.huge
		local from = if s.me and s.me.root.Parent then s.me.root.Position else homeSpot(s)
		for _, pick in s.picks do
			local distance = (pick.part.Position - from).Magnitude
			if distance < bestDistance then
				best, bestDistance = pick.part, distance
			end
		end
		if best then
			return best.Name, best.Position
		end
		return place(goal.At)
	elseif goal.Kind == "Event" then
		return place(goal.At)
	end
	return place((AdventureConfig.Creatures[goal.Of] or AdventureConfig.Foes[goal.Of]).Place)
end

function refresh(s)
	local quest, record = current(s)
	local story = Profile.story(s.player, s.class) or s.blank
	local state = s.state
	local lines = {}
	for i, goal in quest.Goals do
		local have = if record.active then record.have[i] or 0 else 0
		table.insert(lines, (if have >= goal.Need then "✓ " else "• ") .. goal.Text .. (if goal.Need > 1 then "  " .. have .. "/" .. goal.Need else ""))
	end
	local i = unfinished(quest, record)
	local back = AdventureConfig.Npcs[quest.Back or quest.Npc].Name
	local title = AdventureConfig.title(s.class, story.step)
	state:SetAttribute("Class", s.class)
	state:SetAttribute("Job", title or Config.Classes[s.class].Name)
	state:SetAttribute("Level", AdventureConfig.levelOf(story.exp))
	state:SetAttribute("QuestTitle", quest.Title)
	state:SetAttribute("QuestText", if not record.active then AdventureConfig.Npcs[quest.Npc].Name .. "에게 말을 걸어 보세요"
		elseif not i then "✓ 다 했어요! " .. back .. "에게 돌아가세요"
		else table.concat(lines, "\n"))
	for id, npc in s.npcs do
		local mark, color = "", YELLOW
		if not record.active then
			mark = if quest.Npc == id then "!" else ""
		elseif not i then
			mark = if (quest.Back or quest.Npc) == id then "?" else ""
		elseif quest.Goals[i].Kind == "Talk" then
			mark = if quest.Goals[i].Of == id then "!" else ""
		elseif quest.Npc == id then
			mark, color = "…", GREY
		end
		npc.mark.Text, npc.mark.TextColor3 = mark, color
	end
	-- 주워야 할 물건을 필요한 만큼 놓습니다
	if #s.picks == 0 and record.active then
		for k, goal in quest.Goals do
			if goal.Kind == "Pick" and (record.have[k] or 0) < goal.Need then
				placePicks(s, goal, goal.Need - (record.have[k] or 0))
			end
		end
	end
	local name, at = guide(s, quest, record)
	state:SetAttribute("GuideName", name)
	state:SetAttribute("Guide", at)
end

---------------------------------------------------------------- 산적, 해골, 보스
local function removeFoe(s, i: number)
	local foe = table.remove(s.foes, i)
	Combat.remove(foe.bot.f)
	foe.bot.f.model:Destroy()
end

-- 몸을 키운 보스는 로블록스가 정한 높이로 서면 발이 땅에 묻힙니다. 엉덩이부터 발바닥까지를 직접 재서 맞춥니다.
-- 바닥을 기준으로 재면 계단이나 돌 옆에서 값이 흔들리므로 몸 길이만 봅니다
local function plantFoe(s, f, scale: number)
	for _ = 1, 12 do
		if s.closed or not Combat.isAlive(f) then
			return
		end
		local foot = math.huge
		for _, name in { "LeftFoot", "RightFoot" } do
			local part = f.model:FindFirstChild(name)
			if part then
				foot = math.min(foot, part.Position.Y - part.Size.Y / 2)
			end
		end
		local hip = f.root.Position.Y - f.root.Size.Y / 2 - foot
		if hip > scale * 1.9 and hip < scale * 2.5 and math.abs(hip - f.hum.HipHeight) > 0.03 then
			f.hum.HipHeight = hip
		end
		task.wait(0.25)
	end
end

local function spawnFoe(s, kind: string, at)
	s.foePending += 1
	task.spawn(function()
		local info = AdventureConfig.Foes[kind]
		local ok, err = pcall(function()
			local class = info.Classes[rng:NextInteger(1, #info.Classes)]
			local model = Bot.createModel(class, info.Color)
			if gone(s) or s.closed then
				model:Destroy()
				return
			end
			model.Parent = Workspace
			model:PivotTo(CFrame.new(onGround(s, at) + Vector3.new(0, 3.6 * (info.Scale or 1), 0)))
			local f = Combat.newFighter(s.match, 2, model, class, nil, info.Look, { hpMul = info.Health, dmgMul = info.Damage, boss = info.Boss })
			f.kind = kind
			if info.Scale then
				model:ScaleTo(info.Scale) -- 무기와 장식을 붙인 뒤에 키워야 함께 커집니다
			end
			model:SetAttribute("Label", info.Name)
			if info.Scale then
				task.spawn(plantFoe, s, f, info.Scale)
			end
			local bot = Bot.new(f, info.Level)
			bot.home, bot.sight = world(s, at), if info.Boss then 55 else 34
			table.insert(s.foes, { bot = bot, kind = kind, at = at, slamAt = os.clock() + 6 })
			if info.Boss then
				s.announce(info.Name, 3)
			end
		end)
		if not ok then
			warn("모험 적 생성 실패:", err)
		end
		s.foePending -= 1
	end)
end

-- 보스의 땅 울리기: 빨간 원이 뜨면 밖으로 피하거나 방패로 막습니다
local function slam(s, foe)
	local center = s.me.root.Position
	local ground = Workspace:Raycast(center, Vector3.new(0, -30, 0), Combat.mapParams)
	local spot = if ground then ground.Position else center - Vector3.new(0, 3, 0)
	local RADIUS = 11
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.5, RADIUS * 2, RADIUS * 2)
	ring.CFrame = CFrame.new(spot + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = Color3.fromRGB(255, 60, 50)
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.55
	ring.Anchored = true
	ring.CanCollide, ring.CanQuery, ring.CanTouch = false, false, false
	ring.Parent = s.folder
	task.delay(1.2, function()
		ring:Destroy()
		if s.closed or not s.match.live or not Combat.isAlive(foe.bot.f) then
			return
		end
		Combat.fx(foe.bot.f, "Slam", spot, RADIUS)
		local me = s.me
		if me and Combat.isAlive(me) and flatDistance(me.root.Position, spot) <= RADIUS and math.abs(me.root.Position.Y - spot.Y) < 7 then
			Combat.strike(foe.bot.f, "땅 울리기", me, 22, spot)
		end
	end)
end

local MAX_FOES = 4
local function stepFoes(s)
	local quest, record = current(s)
	local wanted: string? = nil
	if record.active then
		for i, goal in quest.Goals do
			if goal.Kind == "Kill" and AdventureConfig.Foes[goal.Of] and (record.have[i] or 0) < goal.Need then
				wanted = goal.Of
			end
		end
		if not wanted and unfinished(quest, record) then
			wanted = quest.Guard
		end
	end
	local here = s.me.root.Position
	for i = #s.foes, 1, -1 do
		local foe = s.foes[i]
		if not Combat.isAlive(foe.bot.f) then
			foe.deadAt = foe.deadAt or os.clock()
			if os.clock() - foe.deadAt > 2.5 then
				removeFoe(s, i)
				s.foeAt = os.clock() + 4
			end
		elseif foe.bot.f.root.Position.Y < foe.bot.home.Y - 12 then
			removeFoe(s, i) -- 땅 밑으로 떨어졌으면 치우고 다시 부릅니다
		elseif flatDistance(here, foe.bot.home) > 130 or (foe.kind ~= wanted and flatDistance(here, foe.bot.home) > 70) then
			removeFoe(s, i) -- 멀리 떠났으면 치웁니다. 돌아오면 다시 나옵니다
		end
	end
	if not wanted or s.foePending > 0 or os.clock() < s.foeAt then
		return
	end
	local info = AdventureConfig.Foes[wanted]
	local herd = MAP.herds[wanted]
	if flatDistance(here, world(s, herd[1])) > (if info.Boss then 60 else 100) then
		return
	end
	if #s.foes < (if info.Boss then 1 else math.min(MAX_FOES, math.max(2, needed(s, "Kill", wanted)))) then
		-- 비어 있는 자리 중 하나
		local spots = {}
		for _, at in herd do
			local used = false
			for _, foe in s.foes do
				used = used or foe.at == at
			end
			if not used then
				table.insert(spots, at)
			end
		end
		if #spots > 0 then
			spawnFoe(s, wanted, spots[rng:NextInteger(1, #spots)])
		end
	end
end

---------------------------------------------------------------- 매 프레임
local HERDS = { Fish = 8, Slime = 7, Boar = 5, Wolf = 5, Turtle = 5, Bird = 7 }

local function spawnHerds(s)
	for kind, count in HERDS do
		for i = 1, math.min(count, #MAP.herds[kind]) do
			local at = MAP.herds[kind][i]
			table.insert(s.herd, { kind = kind, home = world(s, at), c = nil, respawnAt = 0 })
		end
	end
end

local function stepHerds(s, hero)
	local t = os.clock()
	for _, slot in s.herd do
		if slot.c and not Combat.isAlive(slot.c.f) then
			Creatures.remove(slot.c)
			slot.c, slot.respawnAt = nil, t + 9
		elseif slot.c then
			Creatures.step(slot.c, hero)
		elseif t >= slot.respawnAt then
			slot.c = Creatures.spawn(s.match, slot.kind, slot.home, s.arena.center.Y + MAP.water)
		end
	end
end

local function clearFoes(s)
	for i = #s.foes, 1, -1 do
		removeFoe(s, i)
	end
end

-- 쓰러졌을 때: 그 자리에서 부활하거나 마을에서 깨어날 때까지 기다립니다
local function down(s)
	local state = s.state
	s.match.live = false
	s.revive = nil
	state:SetAttribute("Phase", "Down")
	local deadline = os.clock() + Config.PracticeDownTimeout
	while not gone(s) and not s.revive and not s.change do
		if os.clock() >= deadline then
			s.left = true
			toast(s, "오랫동안 움직임이 없어 대기실로 돌아왔어요")
			return
		end
		stepHerds(s, nil) -- 몬스터를 그 자리에 세워 둡니다
		task.wait(0.05)
	end
	if gone(s) or s.change then
		return
	end
	if s.revive == "Village" then
		clearFoes(s) -- 보스는 처음부터 다시
		swapHero(s, homeSpot(s))
	else
		swapHero(s, s.safeSpot)
	end
	s.match.live = true
	state:SetAttribute("Phase", "Fight")
	refresh(s)
end

local function run(s)
	local state = s.state
	writeSigns(s)
	Arenas.settle(s.arena)
	placeVillagers(s)
	spawnHerds(s)
	local loadEnd = os.clock() + 1
	while not gone(s) and os.clock() < loadEnd do
		task.wait(0.05)
	end
	if gone(s) then
		return
	end
	plantVillagers(s, 0.05)
	swapHero(s, homeSpot(s))
	s.fought = true
	s.match.live = true
	state:SetAttribute("Phase", "Fight")
	refresh(s)
	s.announce("달빛 마을", 3)
	local slowAt, plantAt = 0, 0
	while not gone(s) do
		if s.change then
			-- 직업을 바꾸면 그 직업의 이야기를 이어서 합니다
			s.change = false
			s.class = Lobby.picks[s.player] or s.class
			s.errand, s.errandState, s.offer = nil, nil, nil
			s.match.live = false
			clearFoes(s)
			clearPicks(s)
			swapHero(s, homeSpot(s))
			s.match.live = true
			state:SetAttribute("Phase", "Fight")
			refresh(s)
		end
		local me = s.me
		if not Combat.isAlive(me) then
			task.wait(0.6)
			down(s)
			continue
		end
		local t = os.clock()
		stepHerds(s, me)
		for _, foe in s.foes do
			foe.bot:update()
			if foe.bot.chasing and AdventureConfig.Foes[foe.kind].Boss and t >= foe.slamAt then
				foe.slamAt = t + 7
				slam(s, foe)
			end
		end
		-- 6초 동안 안 맞으면 체력이 천천히 찹니다
		if me.hum.Health < s.lastHealth then
			s.hurtAt = t
		end
		if t >= slowAt then
			slowAt = t + 0.3
			if t - s.hurtAt > 6 then
				me.hum.Health = math.min(me.hum.MaxHealth, me.hum.Health + me.hum.MaxHealth * 0.015)
			end
			if me.hum.FloorMaterial ~= Enum.Material.Air then
				s.safeSpot = me.root.Position + Vector3.new(0, 0.5, 0)
			end
			stepFoes(s)
			local quest, record = current(s)
			local name, at = guide(s, quest, record)
			state:SetAttribute("GuideName", name)
			state:SetAttribute("Guide", at)
		end
		if t >= plantAt then
			plantAt = t + 5
			plantVillagers(s, 0.25) -- 땅이 늦게 만들어지거나 바뀌어도 마을 사람이 묻히지 않게 가끔 다시 잽니다
		end
		s.lastHealth = me.hum.Health
		RunService.Heartbeat:Wait()
	end
end

---------------------------------------------------------------- 바깥에서 부르는 함수
function Adventure.start(player: Player, options: any): boolean
	local class = type(options) == "table" and options.class
	if type(class) == "string" and table.find(Config.Order, class) and not Config.isSoon(class) then
		Lobby.picks[player] = class
	end
	local existing = sessions[player]
	if existing then
		existing.change = true
		return true
	end
	local arena = Arenas.acquire("Village")
	if not arena then
		return false
	end
	nextId += 1
	local state = Instance.new("Folder")
	state.Name = "A" .. nextId
	state:SetAttribute("Mode", "Adventure")
	state:SetAttribute("Phase", "Loading")
	state:SetAttribute("Center", arena.center)
	state:SetAttribute("Map", arena.map)
	state.Parent = ReplicatedStorage.Matches
	local folder = Instance.new("Folder")
	folder.Name = "Adventure" .. nextId
	folder.Parent = Workspace

	local s: any = {
		player = player, class = Lobby.picks[player] or "Warrior", arena = arena, state = state, folder = folder,
		match = Combat.newMatch({ player }), npcs = {}, picks = {}, herd = {}, foes = {}, foePending = 0, foeAt = 0,
		safeSpot = arena.model.Spawn1.Position + Vector3.new(0, 3.2, 0), level = 1, lastHealth = 0, hurtAt = 0,
		left = false, change = false, fought = false, closed = false,
		blank = { step = 1, active = false, have = {}, exp = 0 }, -- 저장 기록을 못 읽었을 때만 씁니다
	}
	s.match.redress = true -- 모험 중에도 옷장에서 바로 갈아입습니다
	s.progress = function(kind: string, of: string, weapon: string?)
		progress(s, kind, of, weapon)
	end
	s.killed = function(target, weapon: string)
		killed(s, target, weapon)
	end
	local announceId = 0
	s.announce = function(message: string, seconds: number)
		announceId += 1
		local id = announceId
		state:SetAttribute("Message", message)
		task.delay(seconds, function()
			if id == announceId then
				state:SetAttribute("Message", "")
			end
		end)
	end
	sessions[player] = s
	Match.enter(player, state.Name, 1)

	task.spawn(function()
		local ok, err = pcall(run, s)
		if not ok and not gone(s) then
			warn("모험 진행 오류:", err)
		end
		sessions[player] = nil
		s.closed = true
		Combat.reset(s.match)
		for _, foe in s.foes do
			foe.bot.f.model:Destroy()
		end
		for _, slot in s.herd do
			if slot.c then
				slot.c.f.model:Destroy()
			end
		end
		folder:Destroy()
		Match.removeCharacter(player)
		Combat.endMatch(s.match)
		Arenas.release(arena)
		Profile.consumeAwakeTrial(player)
		Match.sendBack(player, s.fought)
		state:Destroy()
	end)
	return true
end

-- how: "Gems" | "Gold"는 그 자리에서, "Village"는 마을에서 무료로
function Adventure.revive(player: Player, how: any): string?
	local s = sessions[player]
	if not s or s.state:GetAttribute("Phase") ~= "Down" then
		return nil
	end
	if how == "Gems" or how == "Gold" then
		local ok, problem = Profile.spendRevive(player, how == "Gems")
		if not ok then
			return problem
		end
	elseif how ~= "Village" then
		return nil
	end
	s.revive = how
	-- 화면을 바로 닫습니다. 캐릭터를 불러오는 동안 한 번 더 눌러 값을 두 번 내지 않게
	s.state:SetAttribute("Phase", "Revive")
	return if how == "Village" then "마을에서 깨어났어요" else "바로 부활했어요!"
end

function Adventure.leave(player: Player)
	local s = sessions[player]
	if s then
		s.left = true
	end
end

return Adventure
