-- 봇. 플레이어와 똑같이 Combat.input으로만 공격합니다. 난이도 수치는 Config.Bots에 있습니다
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Climb = require(ReplicatedStorage.Shared.Climb)
local Combat = require(script.Parent.Combat)

local Bot = {}
Bot.__index = Bot

local rng = Random.new()

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- bone: 해골처럼 온몸을 한 가지 색으로 칠할 때
function Bot.createModel(class: string, bone: Color3?): Model
	local look = Instance.new("HumanoidDescription")
	local color = bone or Config.Classes[class].Color
	local skin = bone or Color3.fromRGB(205, 175, 150)
	look.HeadColor, look.LeftArmColor, look.RightArmColor = skin, skin, skin
	look.TorsoColor, look.LeftLegColor, look.RightLegColor = color, color:Lerp(Color3.new(), 0.5), color:Lerp(Color3.new(), 0.5)
	local model = Players:CreateHumanoidModelFromDescriptionAsync(look, Enum.HumanoidRigType.R15)
	model.Name = "연습 봇"
	return model
end

-- level: "Easy" | "Normal" | "Hard"
function Bot.new(fighter, level: string?)
	local skill = Config.Bots[level or Config.FillBot]
	fighter.speedMul = skill.Speed
	fighter.dmgMul *= skill.Damage
	local root = fighter.root :: BasePart
	root:SetNetworkOwner(nil)
	fighter.hum.AutoRotate = false
	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local align = Instance.new("AlignOrientation")
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.RigidityEnabled = true
	align.CFrame = root.CFrame.Rotation
	align.Parent = root
	return setmetatable({
		f = fighter, align = align, level = skill,
		seenAt = nil, restUntil = 0, skipUntil = {},
		home = nil, sight = 0, -- 모험에서 자기 자리를 지키는 봇만 씁니다
		nextThink = 0, strafe = 1, strafeUntil = 0,
		path = nil, pathIndex = 1, pathAt = 0,
		drawFor = nil, guardUntil = 0, guardCheck = 0,
		lastPos = root.Position, stuckAt = 0,
	}, Bot)
end

local function walkable(from: Vector3, to: Vector3): boolean
	local low = Vector3.new(0, -1.2, 0)
	return math.abs(from.Y - to.Y) < 2.5
		and Workspace:Raycast(from + low, (to - from), Combat.mapParams) == nil
end

function Bot:follow(goal: Vector3): Vector3
	local pos = self.f.root.Position
	if walkable(pos, goal) then
		self.path = nil
		return flat(goal - pos)
	end
	local t = os.clock()
	if t > self.pathAt then
		self.pathAt = t + 0.7
		task.spawn(function()
			local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = true })
			local ok = pcall(function()
				path:ComputeAsync(pos, goal)
			end)
			if ok and path.Status == Enum.PathStatus.Success then
				self.path, self.pathIndex = path:GetWaypoints(), 2
			end
		end)
	end
	if self.path then
		local point = self.path[self.pathIndex]
		while point and flat(point.Position - pos).Magnitude < 2.5 do
			self.pathIndex += 1
			point = self.path[self.pathIndex]
			if point and point.Action == Enum.PathWaypointAction.Jump then
				self.f.hum.Jump = true
			end
		end
		if point then
			return flat(point.Position - pos)
		end
	end
	return flat(goal - pos)
end

-- 거리를 유지하면서 옆으로 움직일 방향을 고릅니다
function Bot:kite(targetPos: Vector3, wanted: number): Vector3
	local pos = self.f.root.Position
	local best, bestScore = Vector3.zero, -math.huge
	local side = flat(targetPos - pos).Unit:Cross(Vector3.yAxis) * self.strafe
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local spot = pos + dir * 8
		local score = -math.abs(flat(targetPos - spot).Magnitude - wanted * self.level.Keep) + dir:Dot(side) * 3 * self.level.Dodge
		if Workspace:Raycast(pos + Vector3.new(0, -1.2, 0), dir * 8, Combat.mapParams) then
			score -= 12
		end
		if not Combat.clearView(spot, targetPos) then
			score -= 5
		end
		if score > bestScore then
			best, bestScore = dir, score
		end
	end
	return best
end

function Bot:aimAt(target, speed: number, gravity: number): Vector3
	local origin = self.f.root.Position + Vector3.new(0, 1.5, 0)
	local pos = target.root.Position + Vector3.new(0, 0.4, 0)
	local time = (pos - origin).Magnitude / speed
	pos += flat(target.root.AssemblyLinearVelocity) * time * self.level.Lead
	pos += Vector3.new(0, 0.5 * gravity * time * time, 0)
	local err = math.rad(self.level.AimError)
	local turn = CFrame.Angles(rng:NextNumber(-err, err), rng:NextNumber(-err, err), 0)
	return origin + turn:VectorToWorldSpace(pos - origin)
end

function Bot:press(slot: string, aim: Vector3?)
	Combat.input(self.f, slot, true, aim)
	Combat.input(self.f, slot, false, aim)
	self:rest()
end

-- 한 번 공격한 뒤 난이도만큼 쉽니다
function Bot:rest()
	self.restUntil = os.clock() + rng:NextNumber(self.level.Rest[1], self.level.Rest[2])
end

-- 지금 이 기술을 쓸지. 상대를 알아볼 시간과 쉬는 시간이 지나야 하고, 기술은 난이도 확률로만 씁니다
function Bot:can(slot: string): boolean
	local t = os.clock()
	if Workspace:GetServerTimeNow() < (self.f.ready[slot] or 0) or t < self.restUntil
		or not self.seenAt or t - self.seenAt < self.level.Reaction then
		return false
	end
	if slot == "Skill1" or slot == "Skill2" then
		if t < (self.skipUntil[slot] or 0) then
			return false
		elseif rng:NextNumber() > self.level.Skill then
			self.skipUntil[slot] = t + 4 -- 이번에는 안 쓰고 조금 뒤 다시 생각합니다
			return false
		end
	end
	return true
end

function Bot:warrior(target, targetPos: Vector3, dist: number, sees: boolean, t: number): Vector3
	local f = self.f
	local slots = f.cfg.Slots
	if dist < slots.Primary.Range - 1 and sees then
		self.guardUntil = 0
		if rng:NextNumber() < 0.15 and self:can("Skill2") then
			self:press("Skill2")
		elseif self:can("Primary") then
			self:press("Primary")
		end
	else
		if sees and dist > 9 and dist < 25 and rng:NextNumber() < 0.2 and self:can("Skill1") and walkable(f.root.Position, targetPos) then
			self:press("Skill1")
		end
	end
	-- 상대가 활을 거의 다 당겼으면 가끔 방패를 듭니다
	if target.drawStart and dist > 10 and sees and t > self.guardCheck then
		self.guardCheck = t + 1.2
		if rng:NextNumber() < self.level.Guard then
			self.guardUntil = t + 1.1
		end
	end
	Combat.input(f, "Secondary", t < self.guardUntil)
	return if dist > 4 or not sees then self:follow(targetPos) else Vector3.zero
end

function Bot:archer(target, targetPos: Vector3, dist: number, sees: boolean, _t: number): Vector3
	local f = self.f
	local slots = f.cfg.Slots
	if sees then
		if dist < 6 and self:can("Secondary") then
			self:press("Secondary")
		elseif dist < 15 and self:can("Skill1") then
			self:press("Skill1")
		elseif dist < 32 and self:can("Skill2") then
			self:press("Skill2", self:aimAt(target, slots.Skill2.Speed, Config.ArrowGravity))
		elseif f.drawStart then
			local drawn = Workspace:GetServerTimeNow() - f.drawStart
			self.drawFor = self.drawFor or (if dist < 14 then 0.4 else slots.Primary.DrawTime + rng:NextNumber(0, 0.25))
			if drawn >= self.drawFor then
				self.drawFor = nil
				local power = math.min(1, drawn / slots.Primary.DrawTime)
				local speed = slots.Primary.MinSpeed + (slots.Primary.MaxSpeed - slots.Primary.MinSpeed) * power
				Combat.input(f, "Primary", false, self:aimAt(target, speed, Config.ArrowGravity))
				self:rest()
			end
		elseif self:can("Primary") and (dist > 7 or not self:can("Secondary")) then
			Combat.input(f, "Primary", true)
		end
		return self:kite(targetPos, 48)
	end
	return self:follow(targetPos)
end

function Bot:rogue(target, targetPos: Vector3, dist: number, sees: boolean, _t: number): Vector3
	local f = self.f
	local slots = f.cfg.Slots
	if sees then
		if dist < 20 and self:can("Skill2") then
			self:press("Skill2", self:aimAt(target, slots.Skill2.Speed, slots.Skill2.Gravity))
		elseif dist < 55 and self:can("Primary") then
			self:press("Primary", self:aimAt(target, slots.Primary.Speed, slots.Primary.Gravity))
		elseif dist < 60 and self:can("Secondary") then
			self:press("Secondary", self:aimAt(target, slots.Secondary.Speed, slots.Secondary.Gravity))
		end
	end
	-- 멀리 있거나 위층에 있는 상대는 질주와 벽 타기로 쫓아갑니다
	local above = targetPos.Y - f.root.Position.Y > 5
	if (above and dist < 30 or dist > 45) and self:can("Skill1") then
		self:press("Skill1")
	end
	if above and dist < 30 and (f.climbUntil or 0) > Workspace:GetServerTimeNow() then
		return flat(targetPos - f.root.Position)
	end
	return if sees and dist < 35 then self:kite(targetPos, 20) else self:follow(targetPos)
end

function Bot:mage(target, targetPos: Vector3, dist: number, sees: boolean, _t: number): Vector3
	local f = self.f
	local slots = f.cfg.Slots
	if Combat.isInvisible(f) then
		return self:kite(targetPos, 50) -- 투명일 때는 공격하지 않고 도망
	end
	if not sees then
		return self:follow(targetPos)
	end
	if dist < 40 and self:can("Skill2") then
		self:press("Skill2", self:aimAt(target, slots.Skill2.Speed, slots.Skill2.Gravity))
	elseif dist < 13 and self:can("Skill1") then
		self:press("Skill1")
	elseif self:can("Secondary") and (dist < 14 or f.hum.Health < f.hum.MaxHealth * 0.4) then
		self:press("Secondary")
	elseif self:can("Primary") and dist < 90 then
		self:press("Primary", self:aimAt(target, slots.Primary.Speed, slots.Primary.Gravity))
	end
	return self:kite(targetPos, 36)
end

function Bot:pirate(target, targetPos: Vector3, dist: number, sees: boolean, _t: number): Vector3
	local f = self.f
	local slots = f.cfg.Slots
	if not sees then
		return self:follow(targetPos)
	end
	local above = targetPos.Y - f.root.Position.Y > 6
	local melee = target.class == "Warrior" -- 칼 든 전사는 끌어오지 않고, 붙으면 밧줄로 달아납니다
	if melee and dist < 11 and self:can("Skill1") then
		local away = -flat(targetPos - f.root.Position)
		local dir = if away.Magnitude > 0.1 then away.Unit else Vector3.xAxis
		self:press("Skill1", f.root.Position + dir * 38 - Vector3.new(0, 3.2, 0))
	elseif dist < slots.Secondary.Range - 1 and not above then
		if self:can("Secondary") then
			self:press("Secondary")
		end
	elseif not melee and dist > 10 and dist < slots.Skill2.Range - 8 and self:can("Skill2") then
		self:press("Skill2", self:aimAt(target, slots.Skill2.Speed, 0))
	elseif above and dist < slots.Skill1.Range - 10 and self:can("Skill1") then
		self:press("Skill1", targetPos - Vector3.new(0, 3.2, 0)) -- 상대 발밑에 밧줄을 걸고 날아갑니다
	elseif dist < 85 and self:can("Primary") then
		self:press("Primary", self:aimAt(target, slots.Primary.Speed, 0))
	end
	return self:kite(targetPos, if melee then 34 else 20)
end

-- 살아 있는 상대 중 가장 가까운 적. 투명한 적은 뒤로 미룹니다
function Bot:chooseTarget()
	local best, bestScore = nil, math.huge
	for _, other in self.f.match.fighters do
		if other.team ~= self.f.team and Combat.isAlive(other) then
			local score = (other.root.Position - self.f.root.Position).Magnitude
			if Combat.isInvisible(other) then
				score += 200
			end
			if other == self.target then
				score -= 12 -- 대상을 너무 자주 바꾸지 않도록
			end
			if score < bestScore then
				best, bestScore = other, score
			end
		end
	end
	if best ~= self.target then
		self.target, self.lastSeen = best, nil
	end
	return best
end

-- 모험: 자기 자리에서 멀어진 상대는 쫓지 않고 돌아옵니다
function Bot:watch(target)
	if not target or not self.home then
		return target
	end
	local far = flat(target.root.Position - self.home).Magnitude
	if self.f.hum.Health < self.f.hum.MaxHealth or self.chasing then
		self.chasing = far < self.sight * 1.8
	else
		self.chasing = far < self.sight
	end
	return if self.chasing then target else nil
end

function Bot:goHome()
	local f = self.f
	Combat.input(f, "Secondary", false)
	self.seenAt = nil
	local offset = flat(self.home - f.root.Position)
	if offset.Magnitude > 5 then
		self.align.CFrame = CFrame.lookAt(Vector3.zero, offset)
		local move = self:follow(self.home)
		f.hum:Move(if move.Magnitude > 0.1 then move.Unit else Vector3.zero)
	else
		f.hum:Move(Vector3.zero)
	end
end

function Bot:update()
	local f = self.f
	if not Combat.isAlive(f) then
		return
	end
	local target = self:watch(self:chooseTarget())
	if self.home and not target and f.match.live then
		self:goHome()
		return
	end
	if not target or not f.match.live then
		f.hum:Move(Vector3.zero)
		return
	end
	local pos = f.root.Position
	-- 투명한 상대는 못 봅니다. 마지막으로 본 곳을 찾아갑니다
	local hidden = Combat.isInvisible(target)
	if not hidden or not self.lastSeen then
		self.lastSeen = target.root.Position
	end
	local targetPos = self.lastSeen
	local offset = flat(targetPos - pos)
	local dist = offset.Magnitude
	if dist > 0.5 then
		self.align.CFrame = CFrame.lookAt(Vector3.zero, offset)
	end
	if (f.climbUntil or 0) > Workspace:GetServerTimeNow() and targetPos.Y - pos.Y > 1 then
		Climb(f.root, offset, f.cfg.Slots.Skill1.Speed, Combat.mapParams)
	end
	local t = os.clock()
	if t < self.nextThink then
		return
	end
	self.nextThink = t + 0.1
	if t > self.strafeUntil then
		self.strafeUntil = t + rng:NextNumber(0.8, 2)
		self.strafe = if rng:NextNumber() < 0.5 then 1 else -1
	end
	local sees = not hidden and Combat.clearView(pos + Vector3.new(0, 1.5, 0), targetPos + Vector3.new(0, 0.5, 0))
	self.seenAt = if sees then self.seenAt or t else nil
	local think = if f.class == "Archer" then self.archer
		elseif f.class == "Rogue" then self.rogue
		elseif f.class == "Mage" then self.mage
		elseif f.class == "Pirate" then self.pirate
		else self.warrior
	local move = think(self, target, targetPos, dist, sees, t)
	-- 벽에 걸렸으면 점프
	if (pos - self.lastPos).Magnitude > 1 then
		self.lastPos, self.stuckAt = pos, t
	elseif move.Magnitude > 0.1 and t - self.stuckAt > 0.6 then
		self.stuckAt = t
		f.hum.Jump = true
	end
	f.hum:Move(if move.Magnitude > 0.1 then move.Unit else Vector3.zero)
end

return Bot
