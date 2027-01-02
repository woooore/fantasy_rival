-- 전투 판정. 피해, 재사용 대기시간, 명중은 모두 서버에서만 계산합니다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AdventureConfig = require(ReplicatedStorage.Shared.AdventureConfig)
local Config = require(ReplicatedStorage.Shared.Config)
local Push = require(ReplicatedStorage.Shared.Push)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local Items = require(ReplicatedStorage.Shared.Items)
local Remotes = ReplicatedStorage.Remotes

local Combat = {}
local matches = {} -- 동시에 진행 중인 대전들. 서로 영향을 주지 않습니다
local nextArrowId = 0
local handlers = {}

local mapParams = RaycastParams.new()
mapParams.FilterType = Enum.RaycastFilterType.Include
mapParams.FilterDescendantsInstances = { Workspace:WaitForChild("Arenas"), Workspace:WaitForChild("Lobby"), Workspace.Terrain }
mapParams.IgnoreWater = true
Combat.mapParams = mapParams

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function flatUnit(v: Vector3, fallback: Vector3): Vector3
	local f = flat(v)
	return if f.Magnitude > 0.01 then f.Unit else fallback
end

-- 같은 대전에 있는 사람에게만 효과를 보냅니다
local function fx(f, ...)
	for _, player in f.match.players do
		if player.Parent then
			Remotes.Fx:FireClient(player, ...)
		end
	end
end

function Combat.newMatch(players: { Player })
	local match = {
		players = players,
		fighters = {},
		arrows = {},
		live = false, -- 라운드 진행 중일 때만 공격 가능
		play = false, -- 대기실: 무기를 휘두를 수만 있고 피해는 없습니다
		token = 0, -- 라운드가 바뀌면 이전 라운드의 지연 공격을 무효로 만듭니다
	}
	table.insert(matches, match)
	return match
end

function Combat.endMatch(match)
	match.live = false
	match.token += 1
	local i = table.find(matches, match)
	if i then
		table.remove(matches, i)
	end
end

function Combat.isAlive(f): boolean
	return f.model.Parent ~= nil and f.root.Parent ~= nil and f.hum.Health > 0
end

function Combat.clearView(from: Vector3, to: Vector3): boolean
	return Workspace:Raycast(from, to - from, mapParams) == nil
end

-- 몸이 조금이라도 보이면 닿는 것으로 봅니다. 가슴끼리만 보면 낮은 난간이나 언덕에 가려 헛칩니다
local HEAD = Vector3.new(0, 1.6, 0)
local function exposed(from: Vector3, target): boolean
	local chest = target.root.Position
	return Combat.clearView(from, chest) or Combat.clearView(from, chest + HEAD)
end
local function reaches(f, target): boolean
	return exposed(f.root.Position, target) or exposed(f.root.Position + HEAD, target)
end

-- 모험 레벨에 맞춰 체력과 공격력을 바꾸고 체력을 가득 채웁니다
function Combat.setLevel(f, level: number)
	f.hum.MaxHealth = math.round(f.cfg.Health * (1 + (level - 1) * 0.08))
	f.hum.Health = f.hum.MaxHealth
	f.dmgMul = 1 + (level - 1) * 0.06
end

-- 모험에서 배운 기술 (move: F 이동기, awake: 각성). duel이면 대결용 세기(Duel)로 씁니다
-- 배운 기술의 수치가 f.adventure.move와 awake에 들어가고, 안 배웠으면 nil입니다. 레벨로 오른 체력과 공격력은 모험에서만 씁니다
function Combat.learn(f, move: boolean, awake: boolean, duel: boolean?)
	local info = AdventureConfig.Classes[f.class]
	if not info then
		return
	end
	f.adventure = f.adventure or {}
	f.adventure.move = if not move then nil elseif duel then info.Move.Duel else info.Move
	f.adventure.awake = if not awake then nil elseif duel then info.Awake.Duel else info.Awake
	f.model:SetAttribute("AdvMove", if move then info.Move.Name else nil)
	f.model:SetAttribute("AdvMoveCD", if move then f.adventure.move.Cooldown else nil)
end

-- 옷과 무기 스킨을 입힙니다. 싸우던 중에 다시 불러 갈아입혀도 체력과 대기시간은 그대로입니다
function Combat.dress(f, look: any?)
	Cosmetics.apply(f.model, f.class, look)
	local weapon = Items.weapon(f.class, look and look.Weapon)
	f.effect = weapon.Effect -- 전설/특수 무기의 이펙트 (피해는 같음)
	f.shotForm = weapon.ShotForm -- 투사체 외형 스킨 (짱돌, 피자, 버블티 등)
	f.weaponId = weapon.Id -- 킬로그에 그릴 무기
	f.finisher = look and look.Finisher -- 처치 연출 스킨
	f.model:SetAttribute("Effect", f.effect)
end

function Combat.newFighter(match, team: number, model: Model, class: string, player: Player?, look: any?, advOptions: any?)
	local cfg = Config.Classes[class]
	local hum = model:WaitForChild("Humanoid") :: Humanoid
	local maxHp = math.max(10, math.round(cfg.Health * (if advOptions and advOptions.hpMul then advOptions.hpMul else 1)))
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	if not match.play then -- 대기실에서는 체력이 없고 이름표도 로블록스 것을 그대로 씁니다
		hum.MaxHealth = maxHp
		hum.Health = maxHp
		hum.WalkSpeed = 0
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	model:SetAttribute("Team", team)
	model:SetAttribute("Class", class)
	if advOptions and advOptions.boss then
		model:SetAttribute("Boss", true)
	end

	local shield = cfg.Slots.Secondary.MaxGuard
	local f = {
		match = match,
		team = team,
		model = model,
		hum = hum,
		root = model:WaitForChild("HumanoidRootPart") :: BasePart,
		class = class,
		adventure = advOptions,
		dmgMul = if advOptions and advOptions.dmgMul then advOptions.dmgMul else 1,
		cfg = cfg,
		player = player,
		hold = {}, -- 누르고 있는 버튼
		buffer = {}, -- 살짝 먼저 누른 입력을 기억
		ready = {}, -- 기술별 다시 쓸 수 있는 시각
		combo = 0,
		lastSwing = 0,
		busyUntil = 0,
		stunUntil = 0,
		slowUntil = 0,
		slowMul = 1,
		hasteUntil = 0,
		drawStart = nil,
		guarding = false,
		guard = shield,
		maxGuard = shield,
		guardHitAt = 0,
		guardBrokenUntil = 0,
		invisibleUntil = 0,
	}
	local mag = cfg.Slots.Primary.Mag
	if mag then
		f.ammo, f.refillAt = mag, 0
		model:SetAttribute("Ammo", mag)
	end
	if shield then
		model:SetAttribute("Guard", shield)
		model:SetAttribute("MaxGuard", shield)
	end
	Combat.dress(f, look)
	table.insert(match.fighters, f)
	return f
end

-- 몬스터: 직업 기술은 없고 Creatures.luau가 직접 움직입니다. 공격은 Combat.strike로 합니다
function Combat.newCreature(match, team: number, model: Model, kind: string)
	local f = {
		match = match, team = team, model = model, creature = true, kind = kind, dmgMul = 1,
		root = model:FindFirstChild("HumanoidRootPart") :: BasePart,
		hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid,
		guarding = false, stunUntil = 0, slowUntil = 0, slowMul = 1, invisibleUntil = 0,
	}
	model:SetAttribute("Creature", true)
	model:SetAttribute("Team", team)
	table.insert(match.fighters, f)
	return f
end

function Combat.remove(f)
	local i = table.find(f.match.fighters, f)
	if i then
		table.remove(f.match.fighters, i)
	end
end

-- 과녁: 맞기만 하고 쓰러지지 않습니다. model에는 HumanoidRootPart가 있어야 합니다
function Combat.newTarget(match, team: number, model: Model)
	local f = {
		match = match, team = team, model = model, isTarget = true,
		root = model:FindFirstChild("HumanoidRootPart") :: BasePart,
		hum = { Health = 1, MaxHealth = 1 },
		stunUntil = 0, slowUntil = 0, slowMul = 1, invisibleUntil = 0,
	}
	table.insert(match.fighters, f)
	return f
end

function Combat.reset(match)
	match.live = false
	match.token += 1
	for _, arrow in match.arrows do
		fx(arrow.owner, "ArrowEnd", arrow.id, arrow.pos, true)
	end
	table.clear(match.arrows)
	table.clear(match.fighters)
end

local function setCooldown(f, slot: string, seconds: number)
	f.ready[slot] = now() + seconds
	f.model:SetAttribute("CD_" .. slot, f.ready[slot])
end

-- 이미 더 오래 쉬는 중이면 그대로 둡니다
local function restAtLeast(f, slot: string, seconds: number)
	if (f.ready[slot] or 0) < now() + seconds then
		setCooldown(f, slot, seconds)
	end
end

local function isReady(f, slot: string): boolean
	return now() >= (f.ready[slot] or 0)
end

local function setGuarding(f, on: boolean)
	if f.guarding ~= on then
		f.guarding = on
		f.model:SetAttribute("Guarding", on)
	end
end

local function cancelDraw(f)
	if f.drawStart then
		f.drawStart = nil
		f.model:SetAttribute("DrawStart", nil)
	end
end

function Combat.isInvisible(f): boolean
	return now() < f.invisibleUntil
end

local function reveal(f)
	if f.invisibleUntil > 0 then
		f.invisibleUntil = 0
		f.model:SetAttribute("InvisibleUntil", nil)
	end
end

local function push(f, velocity: Vector3, duration: number, mode: string?)
	if f.isTarget then
		return
	end
	if f.creature then
		f.shove, f.shoveUntil = flat(velocity), os.clock() + duration
	elseif f.player then
		Remotes.Impulse:FireClient(f.player, velocity, duration, mode)
	else
		Push(f.root, velocity, duration, mode)
	end
end

local function stun(f, seconds: number)
	if f.isTarget then
		return
	end
	f.stunUntil = math.max(f.stunUntil, now() + seconds)
	f.model:SetAttribute("StunUntil", f.stunUntil)
	setGuarding(f, false)
	cancelDraw(f)
end

local function slow(f, mul: number, seconds: number)
	if f.isTarget then
		return
	end
	f.slowMul = mul
	f.slowUntil = now() + seconds
	f.model:SetAttribute("SlowUntil", f.slowUntil)
end

local function who(f)
	return { name = f.model:GetAttribute("Label") or "봇", team = f.team, id = if f.player then f.player.UserId else 0, weapon = f.weaponId }
end

-- 피해를 줍니다. 방패로 막았으면 true를 돌려줍니다. attacker가 weapon(기술 이름)으로 쓰러뜨리면 킬로그에 남습니다
local function damage(attacker, weapon: string, target, amount: number, from: Vector3, kind: string): boolean
	if not target.match.live or not Combat.isAlive(target) then
		return false
	elseif (target.safeUntil or 0) > now() then
		return true -- 개인전에서 막 나온 사람은 막은 것처럼 기절이나 감속도 받지 않습니다
	elseif target.match.play then
		fx(target, "Hit", target.model, 0, "Play") -- 대기실 장난: 맞은 표시만 나고 아무 일도 없습니다
		return true
	end
	amount *= (attacker and attacker.dmgMul or 1)
	local blocked = false
	if target.guarding then
		local shield = target.cfg.Slots.Secondary
		local dir = flatUnit(from - target.root.Position, target.root.CFrame.LookVector)
		local look = flatUnit(target.root.CFrame.LookVector, dir)
		if look:Dot(dir) >= math.cos(math.rad(shield.ArcDegrees / 2)) then
			blocked = true
			target.guard -= amount
			target.guardHitAt = now()
			amount *= 1 - shield.Reduction
			if target.adventure and target.adventure.onEvent then
				target.adventure.onEvent("Block", attacker, weapon)
			end
			if target.guard <= 0 then
				target.guard = 0
				target.guardBrokenUntil = now() + shield.BreakTime
				target.model:SetAttribute("GuardBrokenUntil", target.guardBrokenUntil)
				stun(target, shield.BreakStun)
				fx(target, "GuardBreak", target.model)
			end
			target.model:SetAttribute("Guard", target.guard)
		end
	end
	if not blocked and attacker and attacker.adventure and attacker.adventure.onEvent then
		if kind == "Head" then
			attacker.adventure.onEvent("Head", target, weapon)
		elseif kind == "Back" then
			attacker.adventure.onEvent("Back", target, weapon)
		end
	end
	if not target.isTarget then
		target.hum.Health -= amount
		if target.hum.Health <= 0 then
			if not target.creature then
				fx(target, "Kill", who(attacker), who(target), weapon)
			end
			if target.match.onKill then
				target.match.onKill(attacker, target)
			end
			if attacker and attacker.finisher then
				fx(target, "Finisher", target.root.Position, attacker.finisher)
			end
			if attacker and attacker.adventure then
				if attacker.adventure.awake and Combat.isAlive(attacker) then
					attacker.hum.Health = math.min(attacker.hum.MaxHealth, attacker.hum.Health + attacker.adventure.awake.Heal)
				end
				if attacker.adventure.onEvent then
					attacker.adventure.onEvent("Kill", target, weapon)
				end
			end
		end
	end
	if now() < target.invisibleUntil then
		target.model:SetAttribute("SeenUntil", now() + 0.8) -- 맞은 순간에는 모습과 체력이 잠깐 드러납니다
	end
	fx(target, "Hit", target.model, math.max(1, math.round(amount)), if blocked then "Block" else kind)
	return blocked
end

-- 몬스터의 공격과 보스의 땅 울리기. 플레이어의 방패로 막을 수 있습니다
function Combat.strike(attacker, name: string, target, amount: number, from: Vector3)
	return damage(attacker, name, target, amount, from, "Heavy")
end

Combat.fx = fx

-- already: 이번 휘두르기에 이미 맞은 상대. 한 번에 한 대만 맞게 합니다
local function meleeHit(f, slot, amount: number, kind: string, already: { [any]: boolean })
	local origin = f.root.Position
	local look = flatUnit(f.root.CFrame.LookVector, Vector3.zAxis)
	local minDot = math.cos(math.rad(slot.ArcDegrees / 2))
	for _, target in f.match.fighters do
		if target.team ~= f.team and not already[target] and Combat.isAlive(target) then
			local offset = target.root.Position - origin
			local dist = flat(offset).Magnitude
			if dist <= slot.Range and math.abs(offset.Y) < 8
				and (dist < 2 or look:Dot(flat(offset).Unit) >= minDot)
				and reaches(f, target) then
				already[target] = true
				damage(f, slot.Name, target, amount, origin, kind)
			end
		end
	end
end

-- 무기가 지나가는 동안 계속 확인합니다. 한 순간만 보면 화면에서는 닿았는데 안 맞을 수 있습니다
local function sweep(f, slot, amount: number, kind: string)
	local already = {}
	local myToken, finish = f.match.token, now() + slot.Swing
	while f.match.token == myToken and f.match.live and Combat.isAlive(f) and now() >= f.stunUntil do
		meleeHit(f, slot, amount, kind, already)
		if now() >= finish then
			break
		end
		task.wait()
	end
end

-- 준비 동작 뒤에 실행. 그사이 죽거나 기절하거나 라운드가 끝나면 취소됩니다.
local function after(f, seconds: number, fn: () -> ())
	local myToken = f.match.token
	task.delay(seconds, function()
		if f.match.token == myToken and f.match.live and Combat.isAlive(f) and now() >= f.stunUntil then
			fn()
		end
	end)
end

-- 폭발: 직접 맞은 대상(direct)을 뺀 주변 적에게 피해
local function explode(shot, position: Vector3, direct)
	if not shot.splash then
		return
	end
	fx(shot.owner, "Explode", position, shot.splashRadius, shot.owner.effect)
	local splashName = if shot.name == "화염구" then "화염구 폭발" else shot.name
	for _, target in shot.owner.match.fighters do
		if target.team ~= shot.owner.team and target ~= direct and Combat.isAlive(target)
			and (target.root.Position - position).Magnitude <= shot.splashRadius
			and exposed(position, target) then
			damage(shot.owner, splashName, target, shot.splash, position, "Melee")
		end
	end
end

-- 갈고리에 맞은 상대를 던진 사람 앞으로 끌어옵니다
local function reel(f, target, slot)
	if target.isTarget then
		return
	end
	local offset = f.root.Position - target.root.Position
	local seconds = math.clamp((offset.Magnitude - slot.Near) / slot.PullSpeed, 0, 1)
	stun(target, seconds + slot.Stun)
	if seconds > 0.02 then
		push(target, offset.Unit * slot.PullSpeed, seconds, "Reel")
	end
	fx(f, "Reel", f.model, target.model, math.max(seconds, 0.15))
end

local function hitTarget(shot, target, from: Vector3, head: boolean)
	local mul, kind = 1, "Arrow"
	if head and shot.headMul then
		mul, kind = shot.headMul, "Head"
	end
	local dir = flatUnit(shot.vel, Vector3.zAxis)
	if shot.backMul and shot.backMul > mul and dir:Dot(flatUnit(target.root.CFrame.LookVector, -dir)) > 0.5 then
		mul, kind = shot.backMul, "Back"
	end
	local blocked = damage(shot.owner, shot.name, target, shot.amount * mul, from, kind)
	if shot.frost and not blocked then
		slow(target, shot.frost.SlowMul, shot.frost.SlowTime)
	end
	if shot.pull and not blocked and Combat.isAlive(target) and Combat.isAlive(shot.owner) then
		reel(shot.owner, target, shot.pull)
	end
	-- 도적 모험 각성: 명중 시 주변 적에게 연쇄 충격 피해
	if not blocked and shot.owner.adventure and shot.owner.adventure.awake and shot.owner.class == "Rogue" then
		local bounced = 0
		for _, other in shot.owner.match.fighters do
			if other ~= target and other.team ~= shot.owner.team and Combat.isAlive(other)
				and (other.root.Position - target.root.Position).Magnitude <= 10 then
				bounced += 1
				damage(shot.owner, "연쇄 칼날", other, shot.owner.adventure.awake.Chain, target.root.Position, "Arrow")
				if bounced >= 2 then
					break
				end
			end
		end
	end
end

-- 날아가는 것 전부 (화살, 표창, 단검, 화염구, 얼음 덩어리, 검기, 총알, 갈고리). 바로 앞에서 맞으면 돌려주는 것이 없습니다
-- origin을 주면 몸이 아니라 그 자리에서 나갑니다 (하늘에서 떨어지는 포탄)
local function shoot(f, aim: Vector3, info): any?
	local origin = info.origin or f.root.Position + Vector3.new(0, 1.5, 0)
	local delta = aim - origin
	local dir = if delta.Magnitude > 0.5 then delta.Unit else f.root.CFrame.LookVector
	nextArrowId += 1
	local shot = {
		id = nextArrowId, owner = f, pos = origin, vel = dir * info.speed, life = info.life or Config.ArrowLife, radius = info.radius,
		amount = info.amount, gravity = info.gravity, headMul = info.headMul, backMul = info.backMul, frost = info.frost,
		splash = info.splash, splashRadius = info.splashRadius, name = info.name, pull = info.pull, vanish = info.vanish, near = info.near,
	}
	fx(f, "Arrow", shot.id, origin, shot.vel, info.kind, info.gravity, f.effect, f.shotForm)
	-- 바로 앞에 붙은 적은 겹쳐서 지나갈 수 있어 따로 처리
	for _, target in f.match.fighters do
		if target.team ~= f.team and Combat.isAlive(target) then
			local offset = target.root.Position - f.root.Position
			if not info.origin and offset.Magnitude < 3 and offset:Dot(dir) > 0 then
				hitTarget(shot, target, origin, false)
				explode(shot, target.root.Position, target)
				fx(f, "ArrowEnd", shot.id, target.root.Position, true)
				return nil
			end
		end
	end
	table.insert(f.match.arrows, shot)
	return shot
end

-- 폭탄 화살이 적을 스쳐 지나가는 순간의 위치. 아직 다가가는 중이거나 사이가 벽으로 막혔으면 nil
local function passing(shot, dir: Vector3, reach: number): Vector3?
	for _, target in shot.owner.match.fighters do
		if target.team ~= shot.owner.team and Combat.isAlive(target) then
			local along = (target.root.Position - shot.pos):Dot(dir)
			local point = shot.pos + dir * math.max(along, 0)
			if along > -1 and along < reach and (target.root.Position - point).Magnitude <= shot.near and exposed(point, target) then
				return point
			end
		end
	end
	return nil
end

local function stepArrow(shot, dt: number): boolean
	shot.life -= dt
	shot.vel -= Vector3.new(0, shot.gravity * dt, 0)
	local move = shot.vel * dt
	local wall = Workspace:Raycast(shot.pos, move, mapParams)
	local reach = if wall then wall.Distance else move.Magnitude

	local models = {}
	for _, target in shot.owner.match.fighters do
		if target.team ~= shot.owner.team and Combat.isAlive(target) then
			-- 큰 덩어리는 이미 몸과 겹쳐 있으면 아래 Spherecast가 놓치므로 따로 확인
			if shot.radius and (target.root.Position - shot.pos).Magnitude < shot.radius + 1 then
				hitTarget(shot, target, shot.pos - shot.vel.Unit * 3, false)
				fx(shot.owner, "ArrowEnd", shot.id, shot.pos, true)
				return true
			end
			table.insert(models, target.model)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = models
	local hit = if #models > 0 and reach > 0.01
		then Workspace:Spherecast(shot.pos, shot.radius or Config.ArrowRadius, move.Unit * reach, params)
		else nil
	if hit then
		for _, target in shot.owner.match.fighters do
			if hit.Instance:IsDescendantOf(target.model) then
				local head = hit.Instance.Name == "Head" or hit.Instance:FindFirstAncestorOfClass("Accessory") ~= nil
				hitTarget(shot, target, shot.pos - move.Unit * 3, head)
				explode(shot, hit.Position - move.Unit * 0.5, target)
				break
			end
		end
		fx(shot.owner, "ArrowEnd", shot.id, hit.Position, true)
		return true
	end
	local near = if shot.near and reach > 0.01 then passing(shot, move.Unit, reach) else nil
	if near then
		explode(shot, near, nil)
		fx(shot.owner, "ArrowEnd", shot.id, near, true)
		return true
	end
	if wall then
		explode(shot, wall.Position + wall.Normal * 0.5, nil)
		fx(shot.owner, "ArrowEnd", shot.id, wall.Position, shot.splash ~= nil or shot.radius ~= nil or shot.vanish == true)
		return true
	end
	shot.pos += move
	if shot.life <= 0 then
		fx(shot.owner, "ArrowEnd", shot.id, shot.pos, true)
		return true
	end
	return false
end

-- 움직이는 방향, 멈춰 있으면 보는 방향
local function moveDirection(f): Vector3
	local look = flatUnit(f.root.CFrame.LookVector, Vector3.zAxis)
	local velocity = flat(f.root.AssemblyLinearVelocity)
	return if velocity.Magnitude > 3 then velocity.Unit else look
end

local function currentAim(f): Vector3
	return f.aim or (f.root.Position + f.root.CFrame.LookVector * 50)
end

---------------------------------------------------------------------
-- 기술. 새 직업은 여기에 Kind를 추가하고 Config에 적으면 됩니다.
-- use: 눌렀을 때(또는 누르고 있는 동안), release: 뗐을 때
---------------------------------------------------------------------
handlers.Sword = {
	repeats = true,
	use = function(f, slotName, slot)
		if now() - f.lastSwing > slot.ComboReset then
			f.combo = 0
		end
		local i = f.combo % #slot.Damage + 1
		f.combo = i
		f.lastSwing = now()
		setGuarding(f, false)
		f.busyUntil = now() + slot.Windup + 0.1
		setCooldown(f, slotName, slot.Interval[i])
		fx(f, "Swing", f.model, "Sword" .. i, slot.Interval[i])
		after(f, slot.Windup, function()
			if i == #slot.Damage and f.adventure and f.adventure.awake then
				shoot(f, currentAim(f), {
					name = "검기 폭발", kind = "Wave", gravity = 0, speed = 125, amount = f.adventure.awake.Wave, radius = 1.6,
				})
			end
			sweep(f, slot, slot.Damage[i], if i == #slot.Damage then "Heavy" else "Melee")
		end)
	end,
}

handlers.Shield = { passive = true } -- step에서 처리

handlers.Charge = {
	use = function(f, slotName, slot)
		setGuarding(f, false)
		setCooldown(f, slotName, slot.Cooldown)
		f.busyUntil = now() + slot.Duration
		local dir = flatUnit(f.root.CFrame.LookVector, Vector3.zAxis)
		push(f, dir * slot.Speed, slot.Duration)
		fx(f, "Swing", f.model, "Charge", slot.Duration)
		local myToken, finish = f.match.token, now() + slot.Duration + 0.1
		task.spawn(function()
			while now() < finish and f.match.token == myToken and f.match.live and Combat.isAlive(f) do
				for _, target in f.match.fighters do
					if target.team ~= f.team and Combat.isAlive(target) then
						local offset = target.root.Position - f.root.Position
						if offset.Magnitude <= slot.HitRadius and flat(offset):Dot(dir) > -0.5
							and reaches(f, target) then
							if not damage(f, slot.Name, target, slot.Damage, f.root.Position, "Heavy") then
								stun(target, slot.Stun)
							end
							push(target, dir * 26, 0.2)
							push(f, Vector3.zero, 0.05)
							f.busyUntil = now()
							return
						end
					end
				end
				task.wait()
			end
		end)
	end,
}

handlers.Slam = {
	use = function(f, slotName, slot)
		setGuarding(f, false)
		setCooldown(f, slotName, slot.Cooldown)
		f.busyUntil = now() + slot.Windup + 0.15
		fx(f, "Swing", f.model, "Slam", slot.Windup + 0.3)
		after(f, slot.Windup, function()
			local origin = f.root.Position
			fx(f, "Slam", origin - Vector3.new(0, 2.8, 0), slot.Radius)
			for _, target in f.match.fighters do
				if target.team ~= f.team and Combat.isAlive(target) then
					local offset = target.root.Position - origin
					if flat(offset).Magnitude <= slot.Radius and math.abs(offset.Y) < 7
						and reaches(f, target) then
						if not damage(f, slot.Name, target, slot.Damage, origin, "Heavy") then
							slow(target, slot.SlowMul, slot.SlowTime)
						end
					end
				end
			end
		end)
	end,
}

handlers.Bow = {
	repeats = true,
	use = function(f)
		if not f.drawStart then
			f.drawStart = now()
			f.model:SetAttribute("DrawStart", f.drawStart)
		end
	end,
	release = function(f, slotName, slot, aim)
		if not f.drawStart then
			return
		end
		local power = math.clamp((now() - f.drawStart) / slot.DrawTime, 0, 1)
		cancelDraw(f)
		setCooldown(f, slotName, slot.Interval)
		if power < 0.12 then
			return -- 거의 당기지 않고 놓으면 취소
		end
		fx(f, "Swing", f.model, "Shoot", 0.25)
		local spd = slot.MinSpeed + (slot.MaxSpeed - slot.MinSpeed) * power
		local dmg = slot.MinDamage + (slot.MaxDamage - slot.MinDamage) * power
		shoot(f, aim, {
			name = slot.Name, kind = "Arrow", gravity = Config.ArrowGravity, headMul = slot.HeadMul,
			speed = spd, amount = dmg,
		})
		if f.adventure and f.adventure.awake then
			local origin = f.root.Position + Vector3.new(0, 1.5, 0)
			for _, deg in { -6, 6 } do
				local turn = CFrame.Angles(0, math.rad(deg), 0)
				shoot(f, origin + turn:VectorToWorldSpace(aim - origin), {
					name = "삼연사", kind = "Arrow", gravity = Config.ArrowGravity, headMul = slot.HeadMul,
					speed = spd, amount = dmg * f.adventure.awake.Side,
				})
			end
		end
	end,
}

handlers.Bash = {
	repeats = true,
	use = function(f, slotName, slot)
		cancelDraw(f)
		setCooldown(f, slotName, slot.Cooldown)
		f.busyUntil = now() + slot.Windup + 0.1
		fx(f, "Swing", f.model, "Bash", 0.4)
		after(f, slot.Windup, function()
			sweep(f, slot, slot.Damage, "Melee")
		end)
	end,
}

handlers.SuperJump = {
	use = function(f, slotName, slot)
		cancelDraw(f)
		setCooldown(f, slotName, slot.Cooldown)
		push(f, moveDirection(f) * slot.Speed + Vector3.new(0, slot.Up, 0), slot.Duration, "Launch")
		fx(f, "Leap", f.model)
	end,
}

handlers.BombArrow = {
	use = function(f, slotName, slot, aim)
		cancelDraw(f)
		setCooldown(f, slotName, slot.Cooldown)
		setCooldown(f, "Primary", 0.3)
		fx(f, "Swing", f.model, "Shoot", 0.3)
		shoot(f, aim, {
			name = slot.Name, kind = "Bomb", gravity = Config.ArrowGravity, speed = slot.Speed, amount = slot.Damage,
			splash = slot.Splash, splashRadius = slot.SplashRadius, near = slot.Near,
		})
	end,
}

-- 단검과 표창은 공격속도를 함께 씁니다
local function restThrows(f, seconds: number)
	for name, slot in f.cfg.Slots do
		if slot.Kind == "Throw" then
			setCooldown(f, name, seconds)
		end
	end
end

handlers.Throw = {
	repeats = true,
	use = function(f, _slotName, slot, aim)
		restThrows(f, slot.Cooldown)
		f.busyUntil = now() + 0.18
		-- 단검은 오른손, 표창은 왼손으로 던집니다
		fx(f, "Swing", f.model, if slot.Shot == "Dagger" then "Throw" else "ThrowLeft", 0.3)
		shoot(f, aim, {
			name = slot.Name, kind = slot.Shot, gravity = slot.Gravity, speed = slot.Speed, amount = slot.Damage,
			headMul = slot.HeadMul, backMul = slot.BackMul,
		})
	end,
}

handlers.Fan = {
	use = function(f, slotName, slot, aim)
		setCooldown(f, slotName, slot.Cooldown)
		restThrows(f, slot.Recover)
		fx(f, "Swing", f.model, "Throw", 0.35)
		local origin = f.root.Position + Vector3.new(0, 1.5, 0)
		for i = 1, slot.Count do
			local kind = if i % 2 == 0 then "Dagger" else "Shuriken"
			local turn = CFrame.Angles(0, math.rad((i - (slot.Count + 1) / 2) * slot.SpreadDegrees), 0)
			shoot(f, origin + turn:VectorToWorldSpace(aim - origin), {
				name = slot.Name, kind = kind, gravity = slot.Gravity, speed = slot.Speed, amount = slot.Damage[kind],
			})
		end
	end,
}

handlers.Climb = {
	use = function(f, slotName, slot)
		setCooldown(f, slotName, slot.Duration + slot.Cooldown) -- 효과가 끝난 뒤부터 대기시간을 셉니다
		-- 실제로 오르는 움직임은 캐릭터를 조종하는 쪽(Climb 모듈)에서 처리합니다
		f.climbUntil = now() + slot.Duration
		f.model:SetAttribute("ClimbUntil", f.climbUntil)
	end,
}

handlers.Fireball = {
	repeats = true,
	use = function(f, slotName, slot)
		setCooldown(f, slotName, slot.Cooldown)
		f.busyUntil = now() + slot.Windup
		fx(f, "Swing", f.model, "Cast", 0.45)
		after(f, slot.Windup, function()
			local radiusMul = if f.adventure and f.adventure.awake then f.adventure.awake.Wide else 1
			shoot(f, currentAim(f), {
				name = slot.Name, kind = "Fireball", gravity = slot.Gravity, speed = slot.Speed, amount = slot.Damage,
				splash = slot.Splash, splashRadius = slot.SplashRadius * radiusMul,
			})
		end)
	end,
}

handlers.Vanish = {
	use = function(f, slotName, slot)
		setCooldown(f, slotName, slot.Cooldown)
		f.invisibleUntil = now() + slot.Duration
		f.model:SetAttribute("InvisibleUntil", f.invisibleUntil)
		fx(f, "Puff", f.root.Position)
	end,
}

local function safeBlinkDistance(from: Vector3, dir: Vector3, wanted: number): number
	local ray = Workspace:Raycast(from, dir * wanted, mapParams)
	local sphere = Workspace:Spherecast(from, 1.3, dir * wanted, mapParams)
	local distance = wanted
	if ray then
		distance = math.min(distance, math.max(0, ray.Distance - 1.5))
	end
	if sphere then
		distance = math.min(distance, math.max(0, sphere.Distance - 0.8))
	end
	return distance
end

handlers.Blink = {
	silent = true, -- 써도 투명이 풀리지 않습니다
	use = function(f, slotName, slot)
		setCooldown(f, slotName, slot.Cooldown)
		local from = f.root.Position
		local dir = moveDirection(f)
		local distance = safeBlinkDistance(from, dir, slot.Distance)
		f.root.CFrame = f.root.CFrame.Rotation + from + dir * distance
		if not Combat.isInvisible(f) then
			fx(f, "Puff", from)
			fx(f, "Puff", from + dir * distance)
		end
	end,
}

handlers.IceBall = {
	use = function(f, slotName, slot)
		setCooldown(f, slotName, slot.Cooldown)
		f.busyUntil = now() + slot.Windup + 0.1
		fx(f, "Swing", f.model, "Cast", 0.5)
		after(f, slot.Windup, function()
			local aim = currentAim(f)
			local origin = f.root.Position + Vector3.new(0, 1.5, 0)
			local angles = if f.adventure and f.adventure.awake then { -9, 0, 9 } else { 0 }
			for _, deg in angles do
				local turn = CFrame.Angles(0, math.rad(deg), 0)
				shoot(f, origin + turn:VectorToWorldSpace(aim - origin), {
					name = slot.Name, kind = "IceBall", gravity = slot.Gravity, speed = slot.Speed,
					amount = if deg == 0 then slot.Damage else slot.Damage * f.adventure.awake.Side,
					radius = slot.Radius, frost = slot,
				})
			end
		end)
	end,
}

---------------------------------------------------------------- 해적
handlers.Gun = {
	repeats = true,
	use = function(f, slotName, slot, aim)
		if f.ammo <= 0 then
			f.ammo = slot.Mag
		end
		f.ammo -= 1
		f.model:SetAttribute("Ammo", f.ammo)
		local empty = f.ammo == 0
		f.refillAt = now() + (if empty then slot.Reload else slot.IdleReload)
		setCooldown(f, slotName, if empty then slot.Reload else slot.Interval)
		restAtLeast(f, "Secondary", slot.SwordRest)
		f.busyUntil = now() + 0.1
		fx(f, "Swing", f.model, "Gun", 0.35)
		local boom = if empty and f.adventure then f.adventure.awake else nil -- 2차 전직: 여섯 번째 총알은 터집니다
		shoot(f, aim, {
			name = slot.Name, kind = "Bullet", gravity = 0, speed = slot.Speed, amount = slot.Damage, headMul = slot.HeadMul, vanish = true,
			splash = boom and boom.Boom, splashRadius = boom and boom.Wide,
		})
	end,
}

handlers.Cutlass = {
	repeats = true,
	use = function(f, slotName, slot)
		f.combo = f.combo % 2 + 1 -- 왼쪽, 오른쪽으로 번갈아 벱니다
		setCooldown(f, slotName, slot.Cooldown)
		restAtLeast(f, "Primary", slot.GunRest)
		f.busyUntil = now() + slot.Windup + 0.1
		fx(f, "Swing", f.model, "Sword" .. f.combo, 0.45)
		after(f, slot.Windup, function()
			sweep(f, slot, slot.Damage, "Melee")
		end)
	end,
}

-- 밧줄이 걸리는 곳. 맵 둘레의 안 보이는 벽은 지나가지만, 몸은 그 벽까지만 갑니다
local function ropePoint(f, aim: Vector3, range: number): (Vector3, boolean)
	local from = f.root.Position + HEAD
	local delta = aim - from
	local dir = if delta.Magnitude > 0.5 then delta.Unit else f.root.CFrame.LookVector
	local start, left, stop = from, range, nil
	for _ = 1, 4 do
		local hit = if left > 0 then Workspace:Raycast(start, dir * left, mapParams) else nil
		if not hit then
			break
		elseif hit.Instance.Transparency < 1 then
			return stop or hit.Position, true
		end
		stop = stop or hit.Position
		start = hit.Position + dir * 0.05
		left -= hit.Distance + 0.05
	end
	return from + dir * range, false
end

-- 발밑에 땅이 없거나 막 뛰어오르는 중인지
local function airborne(f): boolean
	return f.root.AssemblyLinearVelocity.Y > 12
		or Workspace:Blockcast(CFrame.new(f.root.Position), Vector3.new(1.6, 0.4, 1.6), Vector3.new(0, -4, 0), mapParams) == nil
end

handlers.Rope = {
	use = function(f, slotName, slot, aim)
		local point, caught = ropePoint(f, aim, slot.Range)
		if not caught then
			setCooldown(f, slotName, slot.Miss)
			fx(f, "Rope", f.model, point, 0.1, false)
			return
		end
		setCooldown(f, slotName, slot.Cooldown)
		local sky = point.Y - f.root.Position.Y >= slot.SkyHeight and airborne(f)
		local far = (point - f.root.Position).Magnitude
		fx(f, "Rope", f.model, point, if sky then 0.45 else far / slot.Speed, true)
		after(f, slot.Throw, function()
			local offset = point - f.root.Position
			if offset.Magnitude < 1 then
				return
			end
			if sky then
				-- 걸린 곳보다 더 높이 올라가면서 그 위를 넘어갑니다
				local gravity = Workspace.Gravity
				local high, away = math.max(0, offset.Y), flat(offset).Magnitude
				local reach = away / slot.Speed -- 아무리 빨라도 걸리는 시간. 멀면 도착할 때까지 안 떨어지게 더 세게 솟습니다
				local up = math.sqrt(2 * gravity * (high + slot.Over))
				if reach > 0.1 then
					up = math.max(up, (high + 6) / reach + gravity * reach / 2)
				end
				up = math.clamp(up, 90, slot.MaxUp)
				local time = up / gravity
				local speed = math.clamp(away / time, 24, slot.Speed)
				local ahead = flatUnit(offset, flatUnit(f.root.CFrame.LookVector, Vector3.zAxis))
				push(f, ahead * speed + Vector3.new(0, up, 0), math.max((away + 7) / speed, time), "Launch")
				fx(f, "Leap", f.model)
			else
				push(f, offset.Unit * slot.Speed, math.clamp((offset.Magnitude - 2.5) / slot.Speed, 0.08, 1), "Rope")
			end
		end)
	end,
}

handlers.Hook = {
	use = function(f, slotName, slot)
		setCooldown(f, slotName, slot.Cooldown)
		f.busyUntil = now() + slot.Windup + 0.1
		fx(f, "Swing", f.model, "Throw", 0.4)
		after(f, slot.Windup, function()
			local shot = shoot(f, currentAim(f), {
				name = slot.Name, kind = "Hook", gravity = 0, speed = slot.Speed, amount = slot.Damage,
				radius = slot.Radius, life = slot.Range / slot.Speed, pull = slot,
			})
			if shot then
				fx(f, "Chain", f.model, shot.id)
			end
		end)
	end,
}

-- 모험 1차 전직 기술 (F 키 / Skill3). 배운 사람은 대결과 연습에서도 대결용 세기로 씁니다
local function tryAdventureMove(f): boolean
	if not f.adventure or not f.adventure.move or not f.match.live or not Combat.isAlive(f) then
		return false
	end
	if now() < f.stunUntil or now() < f.busyUntil or not isReady(f, "Skill3") then
		return false
	end
	local moveCfg, moveName = f.adventure.move, AdventureConfig.Classes[f.class].Move.Name
	setCooldown(f, "Skill3", moveCfg.Cooldown)
	reveal(f)

	if f.class == "Warrior" then
		setGuarding(f, false)
		push(f, moveDirection(f) * 52 + Vector3.new(0, 56, 0), 0.55, "Launch")
		fx(f, "Leap", f.model)
		after(f, 0.55, function()
			local origin = f.root.Position
			fx(f, "Slam", origin - Vector3.new(0, 2.8, 0), 12)
			for _, target in f.match.fighters do
				if target.team ~= f.team and Combat.isAlive(target) then
					local offset = target.root.Position - origin
					if flat(offset).Magnitude <= 12 and math.abs(offset.Y) < 9 then
						if not damage(f, moveName, target, moveCfg.Damage, origin, "Heavy") then
							stun(target, moveCfg.Stun)
						end
					end
				end
			end
		end)
	elseif f.class == "Archer" then
		cancelDraw(f)
		f.ready.Primary = 0
		f.hasteUntil = now() + moveCfg.Haste
		push(f, moveDirection(f) * 60 + Vector3.new(0, 32, 0), 0.36, "Launch")
		fx(f, "Leap", f.model)
	elseif f.class == "Rogue" then
		local best, bestDist = nil, moveCfg.Range
		local aimDir = flatUnit(currentAim(f) - f.root.Position, f.root.CFrame.LookVector)
		for _, target in f.match.fighters do
			if target.team ~= f.team and Combat.isAlive(target) and now() >= target.invisibleUntil then -- 투명한 적은 찾지 못합니다
				local offset = target.root.Position - f.root.Position
				local d = offset.Magnitude
				if d < bestDist and flatUnit(offset, aimDir):Dot(aimDir) > 0.15 then
					best, bestDist = target, d
				end
			end
		end
		fx(f, "Puff", f.root.Position)
		if best then
			local backDir = -flatUnit(best.root.CFrame.LookVector, Vector3.zAxis)
			local dist = safeBlinkDistance(best.root.Position, backDir, 3.8)
			local dest = best.root.Position + backDir * dist
			f.root.CFrame = CFrame.lookAt(dest, Vector3.new(best.root.Position.X, dest.Y, best.root.Position.Z))
			fx(f, "Puff", dest)
		else
			push(f, moveDirection(f) * 64, 0.32)
		end
		f.ready.Primary, f.ready.Secondary = 0, 0
		f.model:SetAttribute("CD_Primary", 0)
		f.model:SetAttribute("CD_Secondary", 0)
	elseif f.class == "Mage" then
		local from = f.root.Position
		local dir = moveDirection(f)
		local dest = from + dir * safeBlinkDistance(from, dir, moveCfg.Distance)
		f.root.CFrame = f.root.CFrame.Rotation + dest
		fx(f, "Puff", from)
		fx(f, "Explode", dest, 8, "Storm")
		for _, target in f.match.fighters do
			if target.team ~= f.team and Combat.isAlive(target) and (target.root.Position - dest).Magnitude <= 9 then
				if not damage(f, moveName, target, moveCfg.Damage, dest, "Melee") then
					slow(target, moveCfg.SlowMul, moveCfg.SlowTime)
				end
			end
		end
	elseif f.class == "Pirate" then
		-- 조준한 곳에 빨간 표시가 뜨고, 잠시 뒤 하늘에서 포탄이 떨어집니다. 지붕이 있으면 지붕에서 터집니다
		local from = f.root.Position + Vector3.new(0, 1.5, 0)
		local offset = currentAim(f) - from
		local spot = from + (if offset.Magnitude > moveCfg.Range then offset.Unit * moveCfg.Range else offset)
		local path = spot - from
		local wall = if path.Magnitude > 0.1 then Workspace:Raycast(from, path, mapParams) else nil
		if wall then
			spot = wall.Position + wall.Normal * 0.5
		end
		local ground = Workspace:Raycast(spot + Vector3.new(0, 0.5, 0), Vector3.new(0, -60, 0), mapParams)
		if ground then
			spot = ground.Position
		end
		fx(f, "Swing", f.model, "Cast", 0.45)
		fx(f, "Mark", spot, moveCfg.Radius, moveCfg.Delay + 0.5)
		after(f, moveCfg.Delay, function()
			shoot(f, spot, {
				name = moveName, kind = "Cannonball", gravity = 0, speed = 90, amount = moveCfg.Damage, radius = 1.4,
				splash = moveCfg.Damage, splashRadius = moveCfg.Radius, origin = spot + Vector3.new(0, 45, 0),
			})
		end)
	end
	return true
end

local function tryUse(f, slotName: string): boolean
	local slot = f.cfg.Slots[slotName]
	local handler = handlers[slot.Kind]
	if handler.passive or not f.match.live or not Combat.isAlive(f) then
		return false
	end
	if now() < f.stunUntil or now() < f.busyUntil or not isReady(f, slotName) then
		return false
	end
	if not handler.silent then
		reveal(f) -- 공격하면 투명이 풀립니다
	end
	handler.use(f, slotName, slot, currentAim(f))
	return true
end

-- 플레이어와 봇이 똑같이 사용하는 입력 함수
function Combat.input(f, slotName: string, down: boolean, aim: Vector3?)
	if f.match.play and slotName ~= "Primary" then
		return -- 대기실에서 E는 문과 상점을 여는 키라서 기본 무기만 씁니다
	end
	if slotName == "Skill3" then
		if aim then
			f.aim = aim
		end
		if down then
			tryAdventureMove(f)
		end
		return
	end
	local slot = f.cfg.Slots[slotName]
	if not slot then
		return
	end
	if aim then
		f.aim = aim
	end
	if down then
		f.hold[slotName] = true
		if not tryUse(f, slotName) then
			f.buffer[slotName] = now() + 0.25
		end
	else
		f.hold[slotName] = nil
		local handler = handlers[slot.Kind]
		if handler.release then
			f.buffer[slotName] = nil
			if f.match.live and Combat.isAlive(f) and now() >= f.stunUntil then
				handler.release(f, slotName, slot, currentAim(f))
			end
		end
	end
end

local function stepFighter(f, dt: number)
	local t = now()
	local slots = f.cfg.Slots
	if f.ammo and f.ammo < slots.Primary.Mag and t >= f.refillAt then
		f.ammo = slots.Primary.Mag
		f.model:SetAttribute("Ammo", f.ammo)
	end
	for _, name in Config.Slots do
		local handler = handlers[slots[name].Kind]
		if (f.buffer[name] or 0) > t or (handler.repeats and f.hold[name]) then
			if tryUse(f, name) then
				f.buffer[name] = nil
			end
		end
	end

	local speed = if f.match.play then Config.LobbySpeed else Config.Speed[f.class]
	if f.maxGuard then
		local shield = slots.Secondary
		local can = f.hold.Secondary and t >= f.guardBrokenUntil and t >= f.stunUntil and t >= f.busyUntil
		setGuarding(f, can == true)
		if f.guard < f.maxGuard and t >= f.guardBrokenUntil and t - f.guardHitAt > shield.RegenDelay then
			f.guard = math.min(f.maxGuard, f.guard + shield.Regen * dt)
			f.model:SetAttribute("Guard", f.guard)
		end
		if f.guarding then
			speed *= shield.SpeedMul
		end
	end
	if f.drawStart then
		speed *= slots.Primary.SpeedMul
	end
	if f.invisibleUntil > 0 then
		if t >= f.invisibleUntil then
			reveal(f)
		else
			speed *= slots.Secondary.SpeedMul
		end
	end
	if (f.climbUntil or 0) > t then
		speed *= slots.Skill1.SpeedMul
	end
	if (f.hasteUntil or 0) > t then
		speed *= 1.45
	end
	speed *= f.speedMul or 1 -- 봇 난이도
	if t < f.slowUntil then
		speed *= f.slowMul
	end
	if not f.match.live or t < f.stunUntil then
		speed = 0
	end
	if f.hum.WalkSpeed ~= speed then
		f.hum.WalkSpeed = speed
	end
	local jump = if speed == 0 then 0 else 7.2
	if f.hum.UseJumpPower then
		f.hum.UseJumpPower = false
	end
	if f.hum.JumpHeight ~= jump then
		f.hum.JumpHeight = jump
	end
end

function Combat.step(dt: number)
	for _, match in matches do
		for _, f in match.fighters do
			if not f.isTarget and not f.creature and Combat.isAlive(f) then
				stepFighter(f, dt)
			end
		end
		for i = #match.arrows, 1, -1 do
			if stepArrow(match.arrows[i], dt) then
				table.remove(match.arrows, i)
			end
		end
	end
end

function Combat.fighterOf(player: Player)
	for _, match in matches do
		for _, f in match.fighters do
			if f.player == player then
				return f
			end
		end
	end
	return nil
end

return Combat
