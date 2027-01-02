-- 보이는 것만 담당: 무기 동작, 화살, 타격 효과, 소리
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Lang = require(ReplicatedStorage.Shared.Lang)
local Target = require(ReplicatedStorage.Shared.Target)
local BowPose = require(script.Parent.BowPose)
local CameraRig = require(script.Parent.CameraRig)
local KillFeed = require(script.Parent.KillFeed)
local ShotSkins = require(script.Parent.ShotSkins)

local player = Players.LocalPlayer
local Effects = {}
Effects.onHit = nil :: ((mine: boolean, kind: string) -> ())?

local folder = Instance.new("Folder")
folder.Name = "Effects"
folder.Parent = Workspace

local rigs = {}
local arrows = {}
local rad = math.rad

-- { 파일, 빠르기, 크기 }. 파일마다 원래 음량이 크게 달라(폭발음이 칼 소리보다 약 23dB 큼) 크기로 맞춥니다
local SOUNDS = {
	Swing = { "action_get_up.mp3", 2.2, 1.6 },
	Shoot = { "action_jump.mp3", 1.9, 1.3 },
	Dash = { "action_get_up.mp3", 1.3, 1.2 },
	Hit = { "action_jump_land.mp3", 1.3, 1.3 },
	Block = { "volume_slider.ogg", 0.7, 0.45 },
	Head = { "volume_slider.ogg", 1.7, 0.45 },
	Slam = { "impact_explosion_03.mp3", 1.4, 0.13 },
	Explode = { "impact_explosion_03.mp3", 1.8, 0.09 },
	Ice = { "impact_explosion_03.mp3", 2.6, 0.09 },
	Gun = { "impact_explosion_03.mp3", 3.4, 0.1 },
	Break = { "impact_explosion_03.mp3", 2.2, 0.12 },
}

local function sound(name: string, position: Vector3)
	local info = SOUNDS[name]
	local anchor = Instance.new("Attachment")
	anchor.Position = position -- Terrain은 원점에 있어 월드 위치와 같습니다
	anchor.Parent = Workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/" .. info[1]
	s.PlaybackSpeed = info[2] * (0.94 + math.random() * 0.12)
	s.Volume = info[3]
	s.RollOffMinDistance = 20
	s.RollOffMaxDistance = 160
	s.Parent = anchor
	s:Play()
	Debris:AddItem(anchor, 3)
end

local function effectPart(size: Vector3, cf: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = size
	p.CFrame = cf
	p.Parent = folder
	return p
end

---------------------------------------------------------------- 팔 동작
-- 관절은 Motor6D(기존)와 AnimationConstraint(새 방식)를 모두 지원합니다.
-- 아바타가 늦게 입혀지면서 관절이 새것으로 교체될 수 있어 주기적으로 다시 찾습니다.
local JOINTS = {
	RightShoulder = "right", ["Right Shoulder"] = "right",
	LeftShoulder = "left", ["Left Shoulder"] = "left",
	RightElbow = "straight", RightWrist = "straight",
	LeftElbow = "straight", LeftWrist = "straight",
	Waist = "waist", Neck = "neck", -- 윗몸을 틀 때만 씁니다
}

local function scan(model: Model, rig)
	rig.scanAt = os.clock() + 0.5
	table.clear(rig.joints)
	table.clear(rig.byName)
	for _, item in model:GetDescendants() do
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			local role = JOINTS[item.Name]
			if role then
				-- R6는 관절 축이 돌아가 있어 기준 회전을 함께 저장합니다
				local base = if item:IsA("Motor6D") then item.C0.Rotation
					elseif item.Attachment0 then item.Attachment0.CFrame.Rotation
					else CFrame.identity
				local joint = { item = item, role = role, base = base, p0 = Vector3.zero, p1 = Vector3.zero }
				if item:IsA("Motor6D") then
					joint.p0, joint.p1 = item.C0.Position, item.C1.Position
				elseif item.Attachment0 and item.Attachment1 then
					joint.p0, joint.p1 = item.Attachment0.Position, item.Attachment1.Position
				end
				table.insert(rig.joints, joint)
				rig.byName[item.Name] = joint
			end
		end
	end
	if model:GetAttribute("Class") == "Archer" and not (rig.line and rig.line.arrow:IsDescendantOf(model)) then -- 활을 바꿔 들면 시위도 새로 겁니다
		rig.line = BowPose.string(model)
	end
end

local function getRig(model: Model)
	local rig = rigs[model]
	if not rig then
		rig = { joints = {}, byName = {}, scanAt = 0, r = CFrame.identity, l = CFrame.identity, yaw = 0, aim = 0, pull = BowPose.REST }
		rigs[model] = rig
	end
	return rig
end

-- 팔을 앞으로 드는 각도, 좌우로 도는 각도
local function arm(raise: number, turn: number, roll: number?): CFrame
	return CFrame.Angles(0, rad(turn), 0) * CFrame.Angles(rad(raise), 0, 0) * CFrame.Angles(0, rad(roll or 0), 0)
end

local SWINGS = {
	Sword1 = { arm(150, -50), arm(35, 55) },
	Sword2 = { arm(80, 75), arm(75, -65) },
	Sword3 = { arm(195, 0), arm(20, 0) },
	Slam = { arm(195, 0), arm(10, 0) },
	Throw = { arm(150, -40), arm(75, 25) },
	Cast = { arm(100, 0), arm(25, 0) },
	-- 전설 무기는 동작도 다릅니다 (이름 뒤에 이펙트 이름). 걸리는 시간은 같습니다
	CastInferno = { arm(125, -70), arm(60, 40) },
	CastStorm = { arm(192, 0), arm(80, 0) },
	CastGalaxy = { arm(140, 65), arm(75, -45) },
	ThrowRaven = { arm(80, 75), arm(85, -60) },
	ThrowStorm = { arm(200, -15), arm(55, 10) },
	ThrowGalaxy = { arm(60, -80), arm(95, 45) },
	Sword1Inferno = { arm(175, -70), arm(20, 70) },
	Sword2Inferno = { arm(50, 85), arm(120, -75) },
}

-- 투명 변신: 적에게는 완전히 안 보이고, 본인과 우리 팀에게는 흐릿하게 보입니다
local function updateInvisible(model: Model, rig, t: number)
	local on = (model:GetAttribute("InvisibleUntil") or 0) > t
	if on then
		rig.hidden = rig.hidden or {}
		local seen = (model:GetAttribute("SeenUntil") or 0) > t
		local value = if model:GetAttribute("Team") == player:GetAttribute("MatchTeam") then 0.7 elseif seen then 0.5 else 1
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") or item:IsA("Decal") then
				if rig.hidden[item] == nil then
					rig.hidden[item] = item.Transparency
				end
				item.Transparency = math.max(rig.hidden[item], value)
			elseif item:IsA("Sound") and value == 1 then
				if rig.hidden[item] == nil then
					rig.hidden[item] = item.Volume
				end
				item.Volume = 0 -- 발소리도 숨김
			elseif item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Light") then
				if rig.hidden[item] == nil then
					rig.hidden[item] = item.Enabled
				end
				item.Enabled = false -- 오라가 위치를 알려 주지 않게
				if item:IsA("ParticleEmitter") then
					item:Clear()
				end
			end
		end
	elseif rig.hidden then
		for item, old in rig.hidden do
			if item:IsA("Sound") then
				item.Volume = old
			elseif item:IsA("BasePart") or item:IsA("Decal") then
				item.Transparency = old
			else
				item.Enabled = old
			end
		end
		rig.hidden = nil
	end
end

-- 기본 걷기 애니메이션이 계산된 뒤, 물리 계산 직전에 불러야 팔 자세가 덮어써집니다
function Effects.updateRigs(dt: number)
	local t = Workspace:GetServerTimeNow()
	local alpha = 1 - math.exp(-22 * dt)
	for model, rig in rigs do
		if not model.Parent then
			rigs[model] = nil
			continue
		end
		if os.clock() > rig.scanAt then
			scan(model, rig)
		end
		updateInvisible(model, rig, t)
		local class = model:GetAttribute("Class")
		local r, l, snap = arm(48, 0), arm(50, -35), alpha
		if class == "Rogue" then
			r, l = arm(55, 5), arm(55, -5)
		elseif class == "Mage" then
			l = arm(20, 0)
		elseif class == "Pirate" then
			r, l = arm(50, 5), arm(64, -5)
		elseif class == "Archer" then
			r, l = arm(10, 0), arm(50, 0)
		end
		if model:GetAttribute("Guarding") then
			l = arm(88, -75)
			r = arm(50, -20)
		end
		local aiming, yaw, pull = false, 0, rig.pull
		local draw = model:GetAttribute("DrawStart")
		if draw then
			local power = math.clamp((t - draw) / Config.Classes.Archer.Slots.Primary.DrawTime, 0, 1)
			l, r = arm(90, -8), arm(90, 10) -- 팔꿈치가 없는 R6용. R15는 아래 BowPose가 덮어씁니다
			aiming, yaw = true, BowPose.YAW
			pull = BowPose.REST + (BowPose.FULL - BowPose.REST) * power
		end
		local swing = rig.swing
		if swing then
			local p = (os.clock() - swing.start) / swing.time
			if p >= 1 then
				rig.swing = nil
			elseif SWINGS[swing.kind] then
				local pose = swing.pose or SWINGS[swing.kind]
				-- 앞 35%는 들어 올리고, 나머지는 빠르게 내려칩니다
				r = if p < 0.35 then pose[1] else pose[2]
				snap = 1 - math.exp(-34 * dt)
			elseif swing.kind == "ThrowLeft" then
				l = if p < 0.35 then arm(150, 40) else arm(75, -25)
				snap = 1 - math.exp(-34 * dt)
			elseif swing.kind == "Gun" then
				-- 총을 앞으로 겨눈 채 쏠 때마다 위로 튕깁니다
				l = if p < 0.3 then arm(118, -6) else arm(90, -6)
				snap = 1 - math.exp(-40 * dt)
			elseif swing.kind == "Charge" then
				l = arm(88, -75)
				snap = 1 - math.exp(-40 * dt)
			elseif swing.kind == "Bash" then
				-- 활을 왼쪽으로 뺐다가 몸을 틀며 오른쪽으로 후려칩니다
				l = if p < 0.3 then arm(95, 75) else arm(75, -60)
				yaw = if p < 0.3 then 35 else -45
				snap = 1 - math.exp(-34 * dt)
			elseif swing.kind == "Shoot" then
				l, r = arm(90, -8), arm(90, 10)
				aiming, yaw = true, BowPose.YAW
				pull = BowPose.FULL + 0.35 -- 놓은 손이 살짝 뒤로 빠집니다
			end
		end
		rig.r = rig.r:Lerp(r, snap)
		rig.l = rig.l:Lerp(l, snap)
		-- 벽을 타는 동안 두 팔을 번갈아 위로 뻗습니다
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (model:GetAttribute("ClimbUntil") or 0) > t and root.AssemblyLinearVelocity.Y > 12 then
			local wave = math.sin(os.clock() * 14) * 35
			rig.r, rig.l = arm(145 + wave, 0), arm(145 - wave, 0)
		end
		-- 활을 겨누는 정도(0~1), 몸을 트는 각도, 시위를 당긴 길이를 부드럽게 바꿉니다
		rig.aim += ((if aiming then 1 else 0) - rig.aim) * (1 - math.exp(-16 * dt))
		rig.yaw += (yaw - rig.yaw) * snap
		rig.pull += ((if aiming then pull else BowPose.REST) - rig.pull) * alpha
		local solved = if rig.aim > 0.02 then BowPose.solve(rig.byName, rig.yaw, rig.pull) else nil
		if rig.line then
			BowPose.updateString(rig.line, if draw then rig.pull else BowPose.REST, draw ~= nil and rig.aim > 0.6)
		end
		local twisting = math.abs(rig.yaw) > 0.5
		for _, joint in rig.joints do
			local pose = if joint.role == "right" then rig.r elseif joint.role == "left" then rig.l else CFrame.identity
			if joint.role == "waist" or joint.role == "neck" then
				-- 머리는 반대로 돌려 계속 앞을 봅니다. 틀지 않을 때는 기본 애니메이션에 맡깁니다
				if not twisting and not rig.twisted then
					continue
				end
				local turn = if not twisting then 0 elseif joint.role == "waist" then rig.yaw else -rig.yaw
				pose = CFrame.Angles(0, rad(turn), 0)
			elseif solved then
				pose = pose:Lerp(solved[joint.item.Name], rig.aim)
			end
			joint.item.Transform = joint.base:Inverse() * pose * joint.base
		end
		rig.twisted = twisting
	end
	-- 오로라 물건은 색이 천천히 흐릅니다
	for i, part in CollectionService:GetTagged("Aurora") do
		part.Color = Color3.fromHSV((part:GetAttribute("Hue") or 0.58) + 0.2 * math.sin(os.clock() * 1.6 + i * 0.7), 0.6, 1)
	end
	-- 새로 생긴 전투원을 찾습니다 (내 카메라 주변 투기장/대기실만 추적해 멀리 떨어진 투기장 부하를 막습니다)
	local camPos = Workspace.CurrentCamera.CFrame.Position
	for model in rigs do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (root.Position - camPos).Magnitude > 300 then
			rigs[model] = nil
		end
	end
	for _, child in Workspace:GetChildren() do
		if child:IsA("Model") and not rigs[child] and child:GetAttribute("Class") then
			local root = child:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and (root.Position - camPos).Magnitude <= 280 then
				getRig(child)
			end
		end
	end
end

---------------------------------------------------------------- 화살
local SHOTS = {
	Arrow = { Color3.fromRGB(235, 220, 180), Vector3.new(0.14, 0.14, 2.8) },
	Bomb = { Color3.fromRGB(255, 120, 40), Vector3.new(0.2, 0.2, 3.2) },
	Shuriken = { Color3.fromRGB(120, 245, 255), Vector3.new(2.6, 0.16, 0.55) },
	Dagger = { Color3.fromRGB(255, 205, 120), Vector3.new(0.16, 0.5, 2) },
	IceBall = { Color3.fromRGB(150, 225, 255), Vector3.new(2.7, 2.7, 2.7) },
	Fireball = { Color3.fromRGB(255, 130, 50), Vector3.new(1.6, 1.6, 1.6) },
	Bullet = { Color3.fromRGB(255, 225, 130), Vector3.new(0.2, 0.2, 3) },
	Hook = { Color3.fromRGB(175, 180, 195), Vector3.new(0.34, 0.34, 1.9) },
	Cannonball = { Color3.fromRGB(45, 45, 52), Vector3.new(2.8, 2.8, 2.8) },
}

-- 갈고리 발 세 개. 끝이 뒤로 휘어 있습니다
local function hookClaws(shaft: Part): (cf: CFrame) -> ()
	local claws = {}
	for i = 0, 2 do
		local turn = CFrame.Angles(0, 0, rad(i * 120))
		for _, piece in {
			{ Vector3.new(0.24, 0.8, 0.24), CFrame.new(0, 0.42, -0.85) * CFrame.Angles(rad(-25), 0, 0) },
			{ Vector3.new(0.2, 0.2, 0.75), CFrame.new(0, 0.85, -0.5) * CFrame.Angles(rad(-18), 0, 0) },
		} do
			local part = effectPart(piece[1], shaft.CFrame, shaft.Color)
			part.Material = Enum.Material.Metal
			part.Parent = shaft
			table.insert(claws, { part = part, offset = turn * piece[2] })
		end
	end
	return function(cf)
		for _, claw in claws do
			claw.part.CFrame = cf * claw.offset
		end
	end
end

-- 폭탄 화살 앞에 달린 까만 폭탄과 깜빡이는 심지
local function bombHead(shaft: Part): (cf: CFrame) -> ()
	shaft.Color, shaft.Material = Color3.fromRGB(120, 78, 42), Enum.Material.Wood
	local bomb = effectPart(Vector3.one * 1.3, shaft.CFrame, Color3.fromRGB(38, 36, 46))
	bomb.Shape = Enum.PartType.Ball
	bomb.Material = Enum.Material.Metal
	bomb.Parent = shaft
	local band = effectPart(Vector3.new(1.36, 1.36, 0.26), shaft.CFrame, Color3.fromRGB(235, 60, 45))
	band.Material = Enum.Material.SmoothPlastic
	band.Parent = shaft
	local spark = effectPart(Vector3.one * 0.45, shaft.CFrame, Color3.fromRGB(255, 220, 90))
	spark.Shape = Enum.PartType.Ball
	spark.Parent = shaft
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 160, 60)
	light.Range = 14
	light.Brightness = 3
	light.Parent = spark
	return function(cf)
		bomb.CFrame = cf * CFrame.new(0, 0, -1.6)
		band.CFrame = bomb.CFrame
		spark.CFrame = cf * CFrame.new(0, 0.85, -1.6)
		spark.Size = Vector3.one * (0.45 + 0.25 * math.sin(os.clock() * 40))
	end
end

local function addArrow(id: number, origin: Vector3, velocity: Vector3, kind: string, gravity: number, effect: string?, shotForm: string?)
	local color, size = (SHOTS[kind] or SHOTS.Arrow)[1], (SHOTS[kind] or SHOTS.Arrow)[2]
	-- 얼음 덩어리, 폭탄 화살, 갈고리, 포탄은 알아보기 쉽게 원래 모습을 지킵니다
	local plain = kind == "Bomb" or kind == "IceBall" or kind == "Hook" or kind == "Cannonball"
	local custom = if not plain then shotForm else nil
	local skin = if not plain then ShotSkins.get(effect) else nil
	if skin then
		color = skin.Second
	end
	if custom == "Stone" then
		color = Color3.fromRGB(145, 142, 138)
		size = if kind == "Dagger" then Vector3.new(0.7, 0.75, 1.35) else Vector3.new(1.15, 0.95, 1.2)
	elseif custom == "Pizza" then
		color = if kind == "Dagger" then Color3.fromRGB(255, 135, 40) else Color3.fromRGB(255, 205, 85)
		size = if kind == "Dagger" then Vector3.new(0.45, 0.45, 2.1) else Vector3.new(1.6, 0.2, 1.8)
	elseif custom == "Card" then
		color = Color3.fromRGB(245, 245, 255)
		size = Vector3.new(1.1, 0.08, 1.65)
	elseif custom == "Note" then
		color = Color3.fromRGB(95, 245, 255)
		size = Vector3.new(0.7, 0.7, 0.7)
	elseif custom == "Heart" then
		color = Color3.fromRGB(255, 105, 165)
		size = Vector3.new(0.22, 0.22, 2.6)
	elseif custom == "Boba" then
		color = Color3.fromRGB(58, 38, 28)
		size = Vector3.new(1.75, 1.75, 1.75)
	elseif custom == "StarCandy" then
		color = Color3.fromRGB(255, 215, 95)
		size = Vector3.new(1.45, 1.45, 1.45)
	elseif custom == "Signal" then
		local palette = { Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 215, 65), Color3.fromRGB(70, 235, 110) }
		color = palette[(id % 3) + 1]
		size = Vector3.new(1.6, 1.6, 1.6)
	elseif custom == "Banana" then
		color = Color3.fromRGB(255, 220, 70)
		size = Vector3.new(0.5, 0.5, 1.7)
	elseif kind == "Wave" then
		color = Color3.fromRGB(255, 200, 85)
		size = Vector3.new(4.2, 0.35, 1.4)
	end

	local shaft = effectPart(size, CFrame.lookAt(origin, origin + velocity), color)
	local width = if kind == "Fireball" then 0.7 elseif kind == "Shuriken" then 0.55 elseif kind == "Dagger" then 0.3 elseif kind == "IceBall" then 1.2 elseif kind == "Bomb" then 0.4 elseif kind == "Cannonball" then 1.2 else 0.12
	local extra: Part? = nil
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, width, size.Z * 0.4), Vector3.new(0, -width, size.Z * 0.4)

	if custom == "Stone" then
		shaft.Material = Enum.Material.Slate
		extra = effectPart(size * 0.85, shaft.CFrame, Color3.fromRGB(118, 115, 112))
		extra.Material = Enum.Material.Slate
		extra.Parent = shaft
	elseif custom == "Pizza" then
		shaft.Material = Enum.Material.SmoothPlastic
		if kind == "Dagger" then
			-- 통당근 + 초록 꼭지
			extra = effectPart(Vector3.new(0.32, 0.32, 0.65), shaft.CFrame, Color3.fromRGB(80, 180, 75))
			extra.Material = Enum.Material.SmoothPlastic
			extra.Parent = shaft
		else
			-- 페퍼로니 토핑
			extra = effectPart(Vector3.new(0.55, 0.28, 0.55), shaft.CFrame, Color3.fromRGB(220, 55, 45))
			extra.Shape = Enum.PartType.Cylinder
			extra.Material = Enum.Material.SmoothPlastic
			extra.Parent = shaft
		end
	elseif custom == "Card" then
		extra = effectPart(Vector3.new(0.45, 0.12, 0.45), shaft.CFrame, Color3.fromRGB(255, 75, 165))
		extra.Parent = shaft
	elseif custom == "Note" then
		shaft.Shape = Enum.PartType.Ball
		extra = effectPart(Vector3.new(0.18, 1.3, 0.55), shaft.CFrame, Color3.fromRGB(255, 90, 205))
		extra.Parent = shaft
	elseif custom == "Heart" then
		extra = effectPart(Vector3.new(0.75, 0.75, 0.75), shaft.CFrame, Color3.fromRGB(255, 85, 150))
		extra.Shape = Enum.PartType.Ball
		extra.Parent = shaft
	elseif custom == "Boba" then
		shaft.Shape = Enum.PartType.Ball
		shaft.Material = Enum.Material.SmoothPlastic
		extra = effectPart(Vector3.one * 0.55, shaft.CFrame, Color3.fromRGB(255, 225, 195))
		extra.Shape = Enum.PartType.Ball
		extra.Transparency = 0.35
		extra.Parent = shaft
	elseif custom == "StarCandy" then
		shaft.Shape = Enum.PartType.Ball
		extra = effectPart(Vector3.new(0.45, 2.1, 2.1), shaft.CFrame, Color3.fromRGB(255, 125, 195))
		extra.Parent = shaft
	elseif custom == "Banana" then
		shaft.Material = Enum.Material.SmoothPlastic
		extra = effectPart(Vector3.new(0.28, 0.28, 2.1), shaft.CFrame, Color3.fromRGB(110, 80, 40))
		extra.Material = Enum.Material.SmoothPlastic
		extra.Parent = shaft
	elseif custom == "Signal" then
		shaft.Shape = Enum.PartType.Ball
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 14
		light.Brightness = 3
		light.Parent = shaft
	elseif kind == "Shuriken" then
		extra = effectPart(Vector3.new(0.55, 0.16, 2.6), shaft.CFrame, Color3.new(1, 1, 1))
		extra.Parent = shaft
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 9
		light.Brightness = 2.5
		light.Parent = shaft
	elseif kind == "Dagger" then
		extra = effectPart(Vector3.new(0.3, 0.32, 0.9), shaft.CFrame, Color3.fromRGB(70, 45, 90))
		extra.Material = Enum.Material.Fabric
		extra.Parent = shaft
	elseif kind == "IceBall" then
		shaft.Material = Enum.Material.Ice
		extra = effectPart(size * 0.95, shaft.CFrame, Color3.fromRGB(215, 245, 255))
		extra.Material = Enum.Material.Ice
		extra.Parent = shaft
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 14
		light.Brightness = 2.5
		light.Parent = shaft
	elseif kind == "Cannonball" then
		shaft.Shape = Enum.PartType.Ball
		shaft.Material = Enum.Material.Metal
	elseif kind == "Fireball" then
		shaft.Shape = Enum.PartType.Ball
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 14
		light.Brightness = 3
		light.Parent = shaft
	end
	a0.Parent, a1.Parent = shaft, shaft
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(color)
	trail.Transparency = NumberSequence.new(0.35, 1)
	trail.Lifetime = if kind == "IceBall" then 0.45 elseif kind == "Shuriken" or kind == "Dagger" then 0.32 elseif kind == "Bullet" then 0.08 else 0.22
	trail.FaceCamera = true
	trail.LightEmission = if custom == "Stone" or custom == "Boba" then 0.15 else 0.6
	trail.Parent = shaft
	local skinParts, skinUpdate = nil, nil
	if skin and effect then
		trail.Color = ColorSequence.new(skin.Second, skin.Main)
		trail.Lifetime = 0.4
		skinParts, skinUpdate = ShotSkins.dress(shaft, effect, effectPart)
		ShotSkins.muzzle(origin, velocity, effect, effectPart)
	end
	if kind == "Hook" then
		shaft.Material = Enum.Material.Metal
		skinUpdate = hookClaws(shaft)
	elseif kind == "Bomb" then
		skinUpdate = bombHead(shaft)
	end
	arrows[id] = {
		skinParts = skinParts, skinUpdate = skinUpdate, effect = if skin then effect else nil, boom = kind == "Fireball",
		part = shaft, pos = origin, vel = velocity, gravity = gravity, extra = extra, custom = custom,
		ice = kind == "IceBall" or custom == "Stone", dagger = kind == "Dagger", life = Config.ArrowLife + 0.5,
	}
end

function Effects.updateArrows(dt: number)
	for _, model in CollectionService:GetTagged(Target.TAG) do
		Target.place(model, Workspace:GetServerTimeNow())
	end
	for id, arrow in arrows do
		arrow.life -= dt
		arrow.vel -= Vector3.new(0, arrow.gravity * dt, 0)
		arrow.pos += arrow.vel * dt
		local cf = CFrame.lookAt(arrow.pos, arrow.pos + arrow.vel)
		if arrow.skinUpdate then
			arrow.skinUpdate(cf)
		end
		if arrow.ice then
			cf *= CFrame.Angles(os.clock() * 4, os.clock() * 2.5, 0)
			arrow.extra.CFrame = cf * CFrame.Angles(rad(45), rad(45), 0)
		elseif arrow.dagger then
			cf *= CFrame.Angles(os.clock() * -22, 0, 0)
			arrow.extra.CFrame = cf * CFrame.new(0, 0, 1.4)
		elseif arrow.extra then
			-- 뒤에서도 넓은 면이 보이도록 기울여 돌립니다
			cf *= CFrame.Angles(math.rad(50), 0, 0) * CFrame.Angles(0, os.clock() * 28, 0)
			arrow.extra.CFrame = cf
		end
		arrow.part.CFrame = cf
		if arrow.life <= 0 then
			arrow.part:Destroy()
			arrows[id] = nil
		end
	end
end

---------------------------------------------------------------- 서버 신호
local handlers = {}

function handlers.Swing(model: Model?, kind: string, duration: number)
	if not model then
		return
	end
	local rig = getRig(model)
	local time = math.max(0.3, math.min(duration, 0.6))
	local effect = model:GetAttribute("Effect")
	local skin = ShotSkins.get(effect)
	rig.swing = { kind = kind, start = os.clock(), time = time, pose = if effect then SWINGS[kind .. effect] else nil }
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		sound(if kind == "Gun" then "Gun" elseif kind == "Shoot" or kind:sub(1, 5) == "Throw" then "Shoot" elseif kind == "Charge" then "Dash" else "Swing", root.Position)
	end
	if kind == "Gun" then
		-- 총구의 불꽃
		local muzzle = model:FindFirstChild("Muzzle", true) :: BasePart?
		if muzzle then
			local flash = effectPart(Vector3.one * 0.9, CFrame.new(muzzle.Position), Color3.fromRGB(255, 205, 95))
			flash.Shape = Enum.PartType.Ball
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = flash.Color, 10, 3
			light.Parent = flash
			TweenService:Create(flash, TweenInfo.new(0.1), { Size = Vector3.one * 0.2, Transparency = 1 }):Play()
			Debris:AddItem(flash, 0.12)
		end
	end
	if kind:sub(1, 5) == "Sword" or kind == "Bash" then
		local blade = model:FindFirstChild(if kind == "Bash" then "LimbTip" else "Blade", true) :: BasePart?
		if skin and root and kind ~= "Bash" then
			task.delay(time * 0.38, function()
				if root.Parent then
					ShotSkins.slash(root, kind, effect, effectPart)
				end
			end)
		end
		if blade then
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			-- 형광봉이나 뿅망치처럼 원기둥인 무기는 X가 긴 방향입니다
			local size = blade.Size
			local half = if size.X > size.Z then Vector3.new(size.X / 2, 0, 0) else Vector3.new(0, 0, size.Z / 2)
			a0.Position, a1.Position = half, -half
			a0.Parent, a1.Parent = blade, blade
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1 = a0, a1
			trail.Lifetime = 0.16
			trail.Transparency = NumberSequence.new(0.4, 1)
			trail.LightEmission = 0.8
			if skin then
				trail.Color = ColorSequence.new(skin.Second, skin.Main)
				trail.Lifetime = 0.25
			end
			trail.Parent = blade
			for _, item in { a0, a1, trail } do
				Debris:AddItem(item, 0.45)
			end
		end
	end
end

handlers.Arrow = addArrow

---------------------------------------------------------------- 해적의 밧줄과 갈고리
-- 오른손에서 to에 붙인 점까지 줄을 잇습니다. to가 없어지거나 seconds가 지나면 사라집니다
local function tie(model: Model?, to: BasePart?, color: Color3, seconds: number): BasePart?
	local hand = model and (model:FindFirstChild("RightHand") or model:FindFirstChild("Right Arm")) :: BasePart?
	if not hand or not to then
		return nil
	end
	local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	a.Parent, b.Parent = hand, to
	beam.Attachment0, beam.Attachment1 = a, b
	beam.Width0, beam.Width1 = 0.22, 0.22
	beam.Segments = 1
	beam.FaceCamera = true
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new(0)
	beam.LightInfluence = 0.4
	beam.Parent = b
	Debris:AddItem(a, seconds)
	Debris:AddItem(b, seconds)
	return hand
end

-- seconds: 손을 떠난 밧줄이 걸린 뒤 남아 있는 시간. caught가 아니면 던졌다가 되돌아옵니다
function handlers.Rope(model: Model?, point: Vector3, seconds: number, caught: boolean)
	local hook = effectPart(Vector3.new(0.34, 0.34, 1.5), CFrame.new(point), Color3.fromRGB(175, 180, 195))
	hook.Material = Enum.Material.Metal
	local hand = tie(model, hook, Color3.fromRGB(190, 145, 85), seconds + 0.3)
	if not hand or (point - hand.Position).Magnitude < 0.5 then
		hook:Destroy()
		return
	end
	hook.CFrame = CFrame.lookAt(hand.Position, point)
	TweenService:Create(hook, TweenInfo.new(0.1), { Position = point }):Play()
	if not caught then
		task.delay(0.12, function()
			if hook.Parent and hand.Parent then
				TweenService:Create(hook, TweenInfo.new(0.2), { Position = hand.Position }):Play()
			end
		end)
	end
	Debris:AddItem(hook, seconds + 0.3)
	sound("Dash", hand.Position)
end

-- 날아가는 갈고리와 손을 잇는 쇠사슬
function handlers.Chain(model: Model?, id: number)
	local arrow = arrows[id]
	if arrow then
		tie(model, arrow.part, Color3.fromRGB(165, 170, 185), 2)
	end
end

function handlers.Reel(model: Model?, target: Model?, seconds: number)
	local root = target and target:FindFirstChild("HumanoidRootPart") :: BasePart?
	if tie(model, root, Color3.fromRGB(165, 170, 185), seconds + 0.1) and root then
		sound("Break", root.Position)
	end
end
handlers.Kill = KillFeed.add

function handlers.Explode(position: Vector3, radius: number, effect: string?)
	local skin = ShotSkins.get(effect)
	if skin and effect then
		ShotSkins.burst(position, effect, effectPart, radius)
	end
	local ball = effectPart(Vector3.one * 2, CFrame.new(position), if skin then skin.Main else Color3.fromRGB(255, 150, 60))
	ball.Shape = Enum.PartType.Ball
	ball.Transparency = 0.3
	TweenService:Create(ball, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.one * radius * 2, Transparency = 1,
	}):Play()
	Debris:AddItem(ball, 0.35)
	sound("Explode", position)
end

function handlers.Puff(position: Vector3)
	for _ = 1, 7 do
		local offset = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 3
		local ball = effectPart(Vector3.one * 1.8, CFrame.new(position + offset), Color3.fromRGB(150, 130, 230))
		ball.Shape = Enum.PartType.Ball
		ball.Material = Enum.Material.SmoothPlastic
		ball.Transparency = 0.3
		TweenService:Create(ball, TweenInfo.new(0.5), { Position = position + offset * 2, Size = Vector3.one * 0.3, Transparency = 1 }):Play()
		Debris:AddItem(ball, 0.55)
	end
	sound("Dash", position)
end

-- 슈퍼 점프: 발밑에 먼지 고리와 바람 소리
function handlers.Leap(model: Model?)
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local ring = effectPart(Vector3.new(0.3, 2, 2), CFrame.new(root.Position - Vector3.new(0, 2.7, 0)) * CFrame.Angles(0, 0, rad(90)), Color3.fromRGB(225, 240, 210))
	ring.Shape = Enum.PartType.Cylinder
	ring.Transparency = 0.3
	TweenService:Create(ring, TweenInfo.new(0.35), { Size = Vector3.new(0.3, 12, 12), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.4)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(-0.8, -1.5, 0), Vector3.new(0.8, -1.5, 0)
	a0.Parent, a1.Parent = root, root
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(Color3.fromRGB(200, 240, 170))
	trail.Transparency = NumberSequence.new(0.3, 1)
	trail.Lifetime = 0.5
	trail.Parent = root
	for _, item in { a0, a1, trail } do
		Debris:AddItem(item, 1.2)
	end
	sound("Dash", root.Position)
end

function handlers.ArrowEnd(id: number, position: Vector3, vanish: boolean)
	local arrow = arrows[id]
	if not arrow then
		return
	end
	arrows[id] = nil
	if arrow.effect then
		if not arrow.boom then -- 화염구는 Explode에서 터집니다
			ShotSkins.burst(position, arrow.effect, effectPart)
		end
		for _, part in arrow.skinParts do
			part:Destroy()
		end
	end
	if arrow.ice then
		-- 얼음 조각이 사방으로 튑니다
		for _ = 1, 10 do
			local dir = Vector3.new(math.random() - 0.5, math.random() - 0.2, math.random() - 0.5) * 9
			local shard = effectPart(Vector3.new(0.5, 0.5, 1.3), CFrame.lookAt(position, position + dir), Color3.fromRGB(170, 230, 255))
			shard.Material = Enum.Material.Ice
			TweenService:Create(shard, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = position + dir, Size = Vector3.one * 0.1, Transparency = 0.6,
			}):Play()
			Debris:AddItem(shard, 0.5)
		end
		sound("Ice", position)
	end
	if vanish then
		arrow.part:Destroy()
	else
		-- 벽에 꽂힌 채로 잠시 남습니다
		arrow.part.CFrame = CFrame.lookAt(position, position + arrow.vel) * CFrame.new(0, 0, if arrow.extra then 0.3 else 0.9)
		if arrow.extra then
			arrow.extra.CFrame = arrow.part.CFrame * CFrame.new(0, 0, if arrow.dagger then 1.4 else 0)
		end
		Debris:AddItem(arrow.part, 4)
	end
end

-- 포탄이 떨어질 자리. 시간이 갈수록 안쪽 원이 차오릅니다
function handlers.Mark(position: Vector3, radius: number, seconds: number)
	for i, from in { radius * 2, 1 } do
		local ring = effectPart(Vector3.new(0.3, from, from), CFrame.new(position + Vector3.new(0, 0.15 + i * 0.05, 0)) * CFrame.Angles(0, 0, rad(90)), Color3.fromRGB(255, 70, 50))
		ring.Shape = Enum.PartType.Cylinder
		ring.Transparency = if i == 1 then 0.75 else 0.5
		TweenService:Create(ring, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = Vector3.new(0.3, radius * 2, radius * 2) }):Play()
		Debris:AddItem(ring, seconds)
	end
end

function handlers.Slam(position: Vector3, radius: number)
	local ring = effectPart(Vector3.new(0.4, 2, 2), CFrame.new(position + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, rad(90)), Color3.fromRGB(255, 170, 80))
	ring.Shape = Enum.PartType.Cylinder
	ring.Transparency = 0.35
	TweenService:Create(ring, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.4, radius * 2, radius * 2), Transparency = 1,
	}):Play()
	Debris:AddItem(ring, 0.5)
	sound("Slam", position)
	CameraRig.shake(0.7)
end

function handlers.GuardBreak(model: Model?)
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		sound("Break", root.Position)
	end
end

-- 적을 쓰러뜨렸을 때 터지는 유료/뽑기 처치 연출
function handlers.Finisher(position: Vector3, finisherId: string?)
	if finisherId == "Finisher_Tomb" then
		local stone = effectPart(Vector3.new(3.2, 4.2, 1.1), CFrame.new(position + Vector3.new(0, 14, 0)), Color3.fromRGB(138, 142, 152))
		stone.Material = Enum.Material.Slate
		TweenService:Create(stone, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = position + Vector3.new(0, 0.2, 0),
		}):Play()
		task.delay(0.24, function()
			sound("Slam", position)
			local ring = effectPart(Vector3.new(0.35, 2, 2), CFrame.new(position - Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, rad(90)), Color3.fromRGB(200, 195, 185))
			ring.Shape = Enum.PartType.Cylinder
			ring.Material = Enum.Material.SmoothPlastic
			TweenService:Create(ring, TweenInfo.new(0.45), { Size = Vector3.new(0.2, 14, 14), Transparency = 1 }):Play()
			Debris:AddItem(ring, 0.5)
		end)
		task.delay(2.6, function()
			if stone.Parent then
				TweenService:Create(stone, TweenInfo.new(0.5), { Transparency = 1 }):Play()
			end
		end)
		Debris:AddItem(stone, 3.2)
	elseif finisherId == "Finisher_Coin" then
		sound("Head", position)
		for i = 1, 18 do
			local a = i / 18 * math.pi * 2
			local coin = effectPart(Vector3.new(0.18, 0.9, 0.9), CFrame.new(position) * CFrame.Angles(math.random() * 3, a, 0), Color3.fromRGB(255, 210, 65))
			coin.Shape = Enum.PartType.Cylinder
			local target = position + Vector3.new(math.cos(a) * (4 + math.random() * 5), 5 + math.random() * 5, math.sin(a) * (4 + math.random() * 5))
			TweenService:Create(coin, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = target, Transparency = 1,
			}):Play()
			Debris:AddItem(coin, 0.7)
		end
	elseif finisherId == "Finisher_Meteor" then
		sound("Explode", position)
		local beam = effectPart(Vector3.new(44, 5.5, 5.5), CFrame.new(position + Vector3.new(0, 18, 0)) * CFrame.Angles(0, 0, rad(90)), Color3.fromRGB(155, 110, 255))
		beam.Shape = Enum.PartType.Cylinder
		beam.Transparency = 0.2
		TweenService:Create(beam, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(48, 0.4, 0.4), Transparency = 1,
		}):Play()
		Debris:AddItem(beam, 0.7)
		local ring = effectPart(Vector3.new(0.4, 2, 2), CFrame.new(position - Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, rad(90)), Color3.fromRGB(115, 235, 255))
		ring.Shape = Enum.PartType.Cylinder
		TweenService:Create(ring, TweenInfo.new(0.55), { Size = Vector3.new(0.2, 18, 18), Transparency = 1 }):Play()
		Debris:AddItem(ring, 0.6)
	elseif finisherId == "Finisher_Firework" then
		local rocket = effectPart(Vector3.new(0.5, 1.4, 0.5), CFrame.new(position), Color3.fromRGB(255, 95, 205))
		local top = position + Vector3.new(0, 15, 0)
		TweenService:Create(rocket, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = top }):Play()
		Debris:AddItem(rocket, 0.35)
		task.delay(0.32, function()
			sound("Explode", top)
			local colors = { Color3.fromRGB(255, 90, 205), Color3.fromRGB(95, 245, 255), Color3.fromRGB(255, 225, 95) }
			for i = 1, 22 do
				local dir = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit * (7 + math.random() * 6)
				local spark = effectPart(Vector3.one * 0.85, CFrame.new(top), colors[(i % #colors) + 1])
				spark.Shape = Enum.PartType.Ball
				TweenService:Create(spark, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = top + dir, Size = Vector3.one * 0.15, Transparency = 1,
				}):Play()
				Debris:AddItem(spark, 0.7)
			end
		end)
	end
end

local PLAY_WORDS = { "퍽!", "콩!", "아야!", "톡!" } -- 대기실에서는 피해 숫자 대신 나옵니다
function handlers.Hit(model: Model?, amount: number, kind: string)
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local mine = model == player.Character
	sound(if kind == "Block" then "Block" elseif kind == "Head" or kind == "Back" then "Head" else "Hit", root.Position)
	if mine and kind ~= "Block" and kind ~= "Play" then
		CameraRig.shake(0.5)
	end
	local color = if kind == "Block" then Color3.fromRGB(170, 200, 255)
		elseif kind == "Head" or kind == "Back" or kind == "Play" then Color3.fromRGB(255, 210, 70)
		else Color3.fromRGB(255, 255, 255)
	local anchor = Instance.new("Attachment")
	anchor.Position = root.Position + Vector3.new(math.random() * 2 - 1, 2.5, math.random() * 2 - 1)
	anchor.Parent = Workspace.Terrain
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(if Lang.on then 240 else 120, 40)
	gui.AlwaysOnTop = true
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextSize = if kind == "Head" or kind == "Back" or kind == "Heavy" then 30 else 23
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.3
	label.Text = Lang.t(if kind == "Play" then PLAY_WORDS[math.random(#PLAY_WORDS)] else (if kind == "Block" then "막음 " elseif kind == "Head" then (if (model :: Model):GetAttribute("Target") then "명중! " else "머리! ") elseif kind == "Back" then "뒤치기! " else "") .. amount)
	label.Parent = gui
	TweenService:Create(gui, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = Vector3.new(0, 2.5, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 0.8)

	local flash = Instance.new("Highlight")
	flash.FillColor = if kind == "Block" then Color3.fromRGB(120, 170, 255) elseif kind == "Play" then Color3.fromRGB(255, 225, 120) else Color3.fromRGB(255, 70, 60)
	flash.FillTransparency = 0.45
	flash.OutlineTransparency = 1
	flash.DepthMode = Enum.HighlightDepthMode.Occluded
	flash.Adornee = model
	flash.Parent = folder
	Debris:AddItem(flash, 0.1)
	if Effects.onHit and kind ~= "Play" then
		Effects.onHit(mine, kind)
	end
end

ReplicatedStorage.Remotes.Fx.OnClientEvent:Connect(function(name, ...)
	local handler = handlers[name]
	if handler then
		handler(...)
	end
end)

return Effects
