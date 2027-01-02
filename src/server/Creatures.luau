-- 모험의 몬스터: 물고기, 영새, 슬라임, 멧돼지, 늑대, 바위거북. 모양을 만들고 움직입니다
-- 수치는 AdventureConfig.Creatures에 있습니다. 걷기, 헤엄, 날기 모두 LinearVelocity 하나로 움직입니다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AdventureConfig = require(ReplicatedStorage.Shared.AdventureConfig)
local Attach = require(ReplicatedStorage.Shared.Attach)
local Combat = require(script.Parent.Combat)

local Creatures = {}
local rng = Random.new()
local rgb, V, C = Color3.fromRGB, Vector3.new, CFrame.new
local SMOOTH, GRASS, NEON, SLATE, FABRIC = Enum.Material.SmoothPlastic, Enum.Material.Grass, Enum.Material.Neon, Enum.Material.Slate, Enum.Material.Fabric
local BALL = Enum.PartType.Ball
local BLACK, WHITE = rgb(25, 22, 30), rgb(245, 245, 250)

-- 몸통 크기(맞는 범위)와 장식 { 이름, 크기, 위치, 색, 재질, 모양 }. 앞은 -Z. "Head"를 맞히면 머리 판정
local SHAPES = {
	Fish = { V(1.8, 2, 3.6), {
		{ "Body", V(1, 1.7, 3), C(), rgb(170, 205, 225), SMOOTH },
		{ "Head", V(0.9, 1.3, 1), C(0, 0, -1.8), rgb(140, 185, 215), SMOOTH },
		{ "Tail", V(0.3, 1.9, 1.1), C(0, 0, 1.9), rgb(255, 170, 90), SMOOTH },
		{ "Fin", V(0.3, 0.8, 1.4), C(0, 1.1, 0), rgb(255, 170, 90), SMOOTH },
		{ "Eye", V(1, 0.3, 0.3), C(0, 0.3, -1.9), BLACK, SMOOTH },
	} },
	Bird = { V(2.8, 2, 3), {
		{ "Body", V(1.3, 1.3, 2.2), C(), rgb(130, 215, 255), NEON },
		{ "Head", V(1.1, 1.1, 1.1), C(0, 0.6, -1.4), rgb(215, 245, 255), SMOOTH },
		{ "Beak", V(0.3, 0.3, 0.7), C(0, 0.5, -2.2), rgb(255, 205, 90), SMOOTH },
		{ "Wing", V(2.6, 0.2, 1.3), C(1.7, 0.4, 0) * CFrame.Angles(0, 0, 0.35), rgb(95, 180, 245), SMOOTH },
		{ "Wing", V(2.6, 0.2, 1.3), C(-1.7, 0.4, 0) * CFrame.Angles(0, 0, -0.35), rgb(95, 180, 245), SMOOTH },
		{ "Tail", V(0.8, 0.2, 1.8), C(0, 0.1, 1.8), rgb(85, 60, 130), SMOOTH },
	} },
	Slime = { V(3.4, 2.8, 3.4), {
		{ "Body", V(3.4, 2.4, 3.4), C(0, -0.2, 0), rgb(120, 220, 130), SMOOTH },
		{ "Head", V(2.4, 1.3, 2.4), C(0, 1.2, 0), rgb(150, 235, 155), SMOOTH },
		{ "Eye", V(0.45, 0.7, 0.2), C(0.7, 0.1, -1.75), BLACK, SMOOTH },
		{ "Eye", V(0.45, 0.7, 0.2), C(-0.7, 0.1, -1.75), BLACK, SMOOTH },
	} },
	Boar = { V(2.8, 3.2, 4.8), {
		{ "Body", V(2.6, 2.3, 3.8), C(0, 0.2, 0.3), rgb(110, 75, 55), GRASS },
		{ "Head", V(1.9, 1.8, 1.7), C(0, 0.1, -2.3), rgb(125, 88, 65), GRASS },
		{ "Snout", V(1, 0.8, 0.7), C(0, -0.3, -3.3), rgb(190, 135, 120), SMOOTH },
		{ "Tusk", V(0.25, 0.9, 0.25), C(0.7, 0, -3.3), WHITE, SMOOTH },
		{ "Tusk", V(0.25, 0.9, 0.25), C(-0.7, 0, -3.3), WHITE, SMOOTH },
		{ "Mane", V(0.6, 0.6, 3), C(0, 1.5, 0.2), rgb(60, 40, 32), GRASS },
		{ "Leg", V(0.7, 1, 0.7), C(0.9, -1.2, -1), rgb(75, 52, 40), SMOOTH },
		{ "Leg", V(0.7, 1, 0.7), C(-0.9, -1.2, -1), rgb(75, 52, 40), SMOOTH },
		{ "Leg", V(0.7, 1, 0.7), C(0.9, -1.2, 1.6), rgb(75, 52, 40), SMOOTH },
		{ "Leg", V(0.7, 1, 0.7), C(-0.9, -1.2, 1.6), rgb(75, 52, 40), SMOOTH },
	} },
	Wolf = { V(2.2, 3.4, 4.8), {
		{ "Body", V(1.6, 1.6, 3.4), C(0, 0.2, 0.2), rgb(120, 125, 138), FABRIC },
		{ "Head", V(1.4, 1.3, 1.4), C(0, 1, -2), rgb(140, 145, 158), FABRIC },
		{ "Snout", V(0.7, 0.6, 0.9), C(0, 0.7, -3), rgb(95, 98, 110), FABRIC },
		{ "Eye", V(1, 0.2, 0.15), C(0, 1.2, -2.75), rgb(255, 205, 80), NEON },
		{ "Ear", V(0.35, 0.7, 0.3), C(0.45, 1.9, -1.8), rgb(95, 98, 110), FABRIC },
		{ "Ear", V(0.35, 0.7, 0.3), C(-0.45, 1.9, -1.8), rgb(95, 98, 110), FABRIC },
		{ "Tail", V(0.5, 0.5, 1.8), C(0, 0.6, 2.6) * CFrame.Angles(-0.5, 0, 0), rgb(95, 98, 110), FABRIC },
		{ "Leg", V(0.5, 1.3, 0.5), C(0.55, -1.1, -1.1), rgb(95, 98, 110), FABRIC },
		{ "Leg", V(0.5, 1.3, 0.5), C(-0.55, -1.1, -1.1), rgb(95, 98, 110), FABRIC },
		{ "Leg", V(0.5, 1.3, 0.5), C(0.55, -1.1, 1.5), rgb(95, 98, 110), FABRIC },
		{ "Leg", V(0.5, 1.3, 0.5), C(-0.55, -1.1, 1.5), rgb(95, 98, 110), FABRIC },
	} },
	Turtle = { V(5, 3.4, 5.6), {
		{ "Shell", V(4.8, 2, 4.8), C(0, 0.3, 0), rgb(110, 112, 120), SLATE },
		{ "ShellTop", V(3.2, 1.2, 3.2), C(0, 1.6, 0), rgb(130, 132, 140), SLATE },
		{ "Head", V(1.4, 1.3, 1.6), C(0, 0, -3), rgb(120, 150, 95), SMOOTH },
		{ "Eye", V(1.5, 0.25, 0.25), C(0, 0.3, -3.4), BLACK, SMOOTH },
		{ "Leg", V(1.2, 1, 1.2), C(1.9, -1.2, -1.8), rgb(105, 132, 85), SMOOTH },
		{ "Leg", V(1.2, 1, 1.2), C(-1.9, -1.2, -1.8), rgb(105, 132, 85), SMOOTH },
		{ "Leg", V(1.2, 1, 1.2), C(1.9, -1.2, 1.8), rgb(105, 132, 85), SMOOTH },
		{ "Leg", V(1.2, 1, 1.2), C(-1.9, -1.2, 1.8), rgb(105, 132, 85), SMOOTH },
	} },
}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function build(kind: string, position: Vector3): Model
	local info, shape = AdventureConfig.Creatures[kind], SHAPES[kind]
	local model = Instance.new("Model")
	model.Name = info.Name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = shape[1]
	root.Transparency = 1
	root.CanCollide, root.CanTouch, root.CanQuery = false, false, false -- 화살은 눈에 보이는 몸과 머리에 맞습니다
	root.CFrame = CFrame.new(position)
	root.Parent = model
	model.PrimaryPart = root
	for _, p in shape[2] do
		local part = Attach(model, root, p[1], p[2], p[3], p[4], p[5], if p[1] == "Eye" then nil else p[6])
		part.CanQuery = true -- 조준점과 화살이 닿게
	end
	-- 체력만 쓰는 Humanoid. 걷기와 넘어지기 같은 기본 동작은 모두 끕니다
	local hum = Instance.new("Humanoid")
	hum.RequiresNeck, hum.BreakJointsOnDeath, hum.EvaluateStateMachine = false, false, false
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.MaxHealth, hum.Health = info.Health, info.Health
	hum.Parent = model
	model:SetAttribute("Label", info.Name)
	return model
end

-- home: 태어난 자리, water: 물 높이
function Creatures.spawn(match, kind: string, home: Vector3, water: number)
	local model = build(kind, home + Vector3.new(0, 2, 0))
	local root = model.PrimaryPart :: BasePart
	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local mover = Instance.new("LinearVelocity")
	mover.Attachment0 = attachment
	mover.RelativeTo = Enum.ActuatorRelativeTo.World
	mover.ForceLimitsEnabled = false
	mover.VectorVelocity = Vector3.zero
	mover.Parent = root
	local align = Instance.new("AlignOrientation")
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.MaxTorque = math.huge
	align.Responsiveness = if kind == "Turtle" then 5 else 14
	align.CFrame = CFrame.Angles(0, rng:NextNumber(0, 6), 0)
	align.Parent = root
	model.Parent = Workspace
	root:SetNetworkOwner(nil)
	return {
		f = Combat.newCreature(match, 2, model, kind),
		kind = kind, info = AdventureConfig.Creatures[kind], home = home, water = water, mover = mover, align = align,
		half = root.Size.Y / 2, goal = home, idleUntil = 0, thinkAt = rng:NextNumber(0, 0.2) + os.clock(), attackAt = 0,
		health = model:FindFirstChildOfClass("Humanoid").Health, angryUntil = 0, phase = rng:NextNumber(0, 6),
	}
end

function Creatures.remove(c)
	Combat.remove(c.f)
	c.f.model:Destroy()
end

-- 발밑 땅 높이. 물은 통과하므로 호수에서는 바닥 높이입니다
local function floorY(at: Vector3, up: number): number?
	local hit = Workspace:Raycast(at + Vector3.new(0, up, 0), Vector3.new(0, -90, 0), Combat.mapParams)
	return hit and hit.Position.Y
end

-- 네발 동물은 앞뒤와 좌우 땅 높이를 재서 몸을 기울이고, 튀어나온 땅에 다리가 묻히지 않게 조금 올립니다
local function stand(c, pos: Vector3, ground: number): (number, CFrame)
	local look = flat(c.align.CFrame.LookVector).Unit
	local right = look:Cross(Vector3.yAxis)
	local size = c.f.root.Size
	local long, wide = size.Z * 0.35, size.X * 0.4
	local function rise(offset: Vector3): number
		local y = floorY(pos + offset, 3)
		return if y and math.abs(y - ground) < 2 then y - ground else 0
	end
	local lf, rf = rise(look * long - right * wide), rise(look * long + right * wide)
	local lb, rb = rise(-look * long - right * wide), rise(-look * long + right * wide)
	local pitch, roll = (lf + rf - lb - rb) / 4, (rf + rb - lf - lb) / 4 -- 가운데에서 끝까지 오르는 높이
	local lift = math.max(0, lf - pitch + roll, rf - pitch - roll, lb + pitch + roll, rb + pitch - roll)
	local forward = (look * long + Vector3.new(0, pitch, 0)).Unit
	local up = (right * wide + Vector3.new(0, roll, 0)).Unit:Cross(forward).Unit
	return lift, CFrame.lookAt(Vector3.zero, forward, up)
end

-- 그쪽으로 갈 수 있는지: 벽, 절벽, 물가
local function open(c, dir: Vector3): boolean
	local pos = c.f.root.Position
	if c.info.Move ~= "Fly" then
		-- 가운데와 양옆을 모두 봅니다. 가운데만 보면 옆구리가 바위 속을 지나갑니다
		local side = dir:Cross(Vector3.yAxis) * (c.f.root.Size.X / 2)
		for k = -1, 1 do
			if Workspace:Raycast(pos + side * k, dir * (c.f.root.Size.Z / 2 + 2), Combat.mapParams) then
				return false
			end
		end
	end
	local y = floorY(pos + dir * 4, if c.info.Move == "Fly" then 30 else 5)
	if not y then
		return false
	elseif c.info.Move == "Swim" then
		return y < c.water - 3
	elseif c.info.Move == "Fly" then
		return true
	end
	return y > c.water - 0.5 and math.abs(y - (pos.Y - c.half)) < 5
end

local TURNS = { 0, 40, -40, 80, -80, 125, -125 }
local function steer(c, dir: Vector3): Vector3?
	for _, deg in TURNS do
		local turned = CFrame.Angles(0, math.rad(deg), 0) * dir
		if open(c, turned) then
			return turned
		end
	end
	return nil
end

-- hero: 플레이어 캐릭터 (쓰러져 있으면 nil)
function Creatures.step(c, hero)
	local t = os.clock()
	if t < c.thinkAt then
		return
	end
	c.thinkAt = t + 0.1
	local f, info = c.f, c.info
	local pos = f.root.Position
	local toHero = if hero then hero.root.Position - pos else Vector3.new(999, 0, 0)
	local dist = flat(toHero).Magnitude
	if dist > 150 then
		c.mover.VectorVelocity = Vector3.zero -- 멀리 있으면 쉽니다
		return
	end
	if f.hum.Health < c.health then
		c.angryUntil = t + 7
	end
	c.health = f.hum.Health

	local dir, speed = nil, info.Speed
	local fromHome = flat(pos - c.home).Magnitude
	local sees = hero ~= nil and not Combat.isInvisible(hero)
	local angry = t < c.angryUntil
	local ready = Workspace:GetServerTimeNow() >= f.stunUntil
	if info.Damage and sees and (angry or dist < info.Sight) and flat(hero.root.Position - c.home).Magnitude < 60 then
		if dist <= info.Reach and math.abs(toHero.Y) < 7 then
			if ready and t >= c.attackAt then
				-- 몸을 살짝 들었다가 덮칩니다. 그사이 물러나거나 방패를 들면 됩니다
				c.attackAt = t + info.Rest
				c.thinkAt = t + 0.45
				c.mover.VectorVelocity = c.align.CFrame.LookVector * -3 + Vector3.new(0, 4, 0)
				task.delay(0.4, function()
					if Combat.isAlive(f) and Combat.isAlive(hero) and Workspace:GetServerTimeNow() >= f.stunUntil then
						local now = flat(hero.root.Position - f.root.Position)
						f.shove, f.shoveUntil = (if now.Magnitude > 0.1 then now.Unit else Vector3.zAxis) * 22, os.clock() + 0.15
						if now.Magnitude <= info.Reach + 2 then
							Combat.strike(f, info.Attack, hero, info.Damage, f.root.Position)
						end
					end
				end)
				return
			end
		elseif dist > 1 then
			dir = flat(toHero).Unit
		end
		if dist > 0.5 then
			c.align.CFrame = CFrame.lookAt(Vector3.zero, flat(toHero))
		end
	elseif not info.Damage and hero and (angry or (info.Move == "Swim" and dist < 9)) and dist > 0.5 and fromHome < 40 then
		dir, speed = -flat(toHero).Unit, speed * 1.25 -- 도망
	else
		local offset = flat(c.goal - pos)
		if offset.Magnitude < 3 or t > (c.goalUntil or 0) then
			local a = rng:NextNumber(0, math.pi * 2)
			c.goal = c.home + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(4, if info.Move then 20 else 12)
			c.goalUntil = t + rng:NextNumber(4, 8)
			c.idleUntil = t + (if info.Move then 0 else rng:NextNumber(0.5, 3))
		elseif t > c.idleUntil then
			dir, speed = offset.Unit, speed * (if info.Move then 0.8 else 0.5)
		end
	end
	if dir then
		dir = steer(c, dir)
	end
	if Workspace:GetServerTimeNow() < f.slowUntil then
		speed *= f.slowMul
	end
	local velocity = if dir and ready then dir * speed else Vector3.zero
	if t < (f.shoveUntil or 0) and f.shove.Magnitude > 0.1 then
		velocity = if open(c, f.shove.Unit) then f.shove else Vector3.zero
	elseif dir and velocity.Magnitude > 0 then
		c.align.CFrame = CFrame.lookAt(Vector3.zero, dir)
	end

	-- 높이: 땅 위에 서거나, 물속에 있거나, 땅에서 떨어져 납니다
	local ground = floorY(pos, if info.Move == "Fly" then 30 else 5)
	local want = pos.Y
	if info.Move == "Swim" then
		want = c.water - 1.7 + math.sin(t * 1.3 + c.phase) * 0.5
	elseif ground then
		want = ground + c.half
		if info.Move == "Fly" then
			want = ground + info.Height + math.sin(t * 1.6 + c.phase) * 1.5
		elseif c.kind == "Slime" and velocity.Magnitude > 0 then
			want += math.abs(math.sin(t * 6 + c.phase)) * 1.6 -- 통통
		elseif not info.Move and c.kind ~= "Slime" then
			local lift, tilt = stand(c, pos, ground)
			want += lift
			c.align.CFrame = tilt
		end
	end
	c.mover.VectorVelocity = Vector3.new(velocity.X, math.clamp((want - pos.Y) * 7, -30, 30), velocity.Z)
end

return Creatures
