-- 보이는 것만 담당: 무기 동작, 화살, 타격 효과, 소리
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local CameraRig = require(script.Parent.CameraRig)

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
}
local BOW = { BowGrip = true, Limb = true, LimbTip = true, String = true }
local DAGGER = { DaggerHandle = true, DaggerBlade = true }

local function scan(model: Model, rig)
	rig.scanAt = os.clock() + 0.5
	table.clear(rig.joints)
	table.clear(rig.bow)
	table.clear(rig.dagger)
	for _, item in model:GetDescendants() do
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			local role = JOINTS[item.Name]
			if role then
				-- R6는 관절 축이 돌아가 있어 기준 회전을 함께 저장합니다
				local base = if item:IsA("Motor6D") then item.C0.Rotation
					elseif item.Attachment0 then item.Attachment0.CFrame.Rotation
					else CFrame.identity
				table.insert(rig.joints, { item = item, role = role, base = base })
			end
		elseif item:IsA("BasePart") then
			if BOW[item.Name] then
				table.insert(rig.bow, item)
			elseif DAGGER[item.Name] then
				table.insert(rig.dagger, item)
			end
		end
	end
end

local function getRig(model: Model)
	local rig = rigs[model]
	if not rig then
		rig = { joints = {}, bow = {}, dagger = {}, scanAt = 0, daggerUntil = 0, r = CFrame.identity, l = CFrame.identity }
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
	Dagger = { arm(110, -45), arm(80, 45) },
	Stab1 = { arm(95, -55), arm(85, 45) },
	Stab2 = { arm(85, 50), arm(80, -45) },
	Stab3 = { arm(160, -10), arm(70, 10) },
	Throw = { arm(150, -40), arm(75, 25) },
	Cast = { arm(100, 0), arm(25, 0) },
}

-- 투명 변신: 적에게는 완전히 안 보이고, 본인과 우리 팀에게는 흐릿하게 보입니다
local function updateInvisible(model: Model, rig, t: number)
	local on = (model:GetAttribute("InvisibleUntil") or 0) > t
	if on then
		rig.hidden = rig.hidden or {}
		local value = if model:GetAttribute("Team") == player:GetAttribute("MatchTeam") then 0.7 else 1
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
		local useDagger = class == "Archer" and os.clock() < rig.daggerUntil and not model:GetAttribute("DrawStart")
		local r, l, snap = arm(48, 0), arm(50, -35), alpha
		if class == "Rogue" then
			r, l = arm(55, 5), arm(55, -5)
		elseif class == "Mage" then
			l = arm(20, 0)
		elseif class == "Archer" then
			if useDagger then
				r, l = arm(65, 5), arm(15, 0)
			else
				r, l = arm(10, 0), arm(50, 0)
			end
			for _, part in rig.bow do
				part.Transparency = if useDagger then 1 else 0
			end
			for _, part in rig.dagger do
				part.Transparency = if useDagger then 0 else 1
			end
		end
		if model:GetAttribute("Guarding") then
			l = arm(88, -75)
			r = arm(50, -20)
		end
		local draw = model:GetAttribute("DrawStart")
		if draw then
			local power = math.clamp((t - draw) / Config.Classes.Archer.Slots.Primary.DrawTime, 0, 1)
			l = arm(90, -8)
			r = arm(90, 30 - 45 * power)
		end
		local swing = rig.swing
		if swing then
			local p = (os.clock() - swing.start) / swing.time
			if p >= 1 then
				rig.swing = nil
			elseif SWINGS[swing.kind] then
				local pose = SWINGS[swing.kind]
				-- 앞 35%는 들어 올리고, 나머지는 빠르게 내려칩니다
				r = if p < 0.35 then pose[1] else pose[2]
				snap = 1 - math.exp(-34 * dt)
			elseif swing.kind == "Charge" then
				l = arm(88, -75)
				snap = 1 - math.exp(-40 * dt)
			elseif swing.kind == "Shoot" then
				l, r = arm(90, -8), arm(95, -40)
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
		for _, joint in rig.joints do
			local pose = if joint.role == "right" then rig.r elseif joint.role == "left" then rig.l else CFrame.identity
			joint.item.Transform = joint.base:Inverse() * pose * joint.base
		end
	end
	-- 오로라 물건은 색이 천천히 흐릅니다
	for i, part in CollectionService:GetTagged("Aurora") do
		part.Color = Color3.fromHSV(0.58 + 0.2 * math.sin(os.clock() * 1.6 + i * 0.7), 0.6, 1)
	end
	-- 새로 생긴 전투원을 찾습니다
	for _, child in Workspace:GetChildren() do
		if child:IsA("Model") and not rigs[child] and child:GetAttribute("Class") then
			getRig(child)
		end
	end
end

---------------------------------------------------------------- 화살
local SHOTS = {
	Arrow = { Color3.fromRGB(235, 220, 180), Vector3.new(0.14, 0.14, 2.8) },
	Frost = { Color3.fromRGB(120, 210, 255), Vector3.new(0.18, 0.18, 2.8) },
	Shuriken = { Color3.fromRGB(120, 245, 255), Vector3.new(2.6, 0.16, 0.55) },
	IceBall = { Color3.fromRGB(150, 225, 255), Vector3.new(2.7, 2.7, 2.7) },
	Fireball = { Color3.fromRGB(255, 130, 50), Vector3.new(1.6, 1.6, 1.6) },
}

local function addArrow(id: number, origin: Vector3, velocity: Vector3, kind: string, gravity: number)
	local color, size = SHOTS[kind][1], SHOTS[kind][2]
	local shaft = effectPart(size, CFrame.lookAt(origin, origin + velocity), color)
	local width = if kind == "Fireball" then 0.7 elseif kind == "Shuriken" then 0.55 elseif kind == "IceBall" then 1.2 else 0.12
	local extra: Part? = nil
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, width, size.Z * 0.4), Vector3.new(0, -width, size.Z * 0.4)
	if kind == "Shuriken" then
		-- 빛나는 날 두 개를 십자로 겹쳐 크게 보이게 합니다
		extra = effectPart(Vector3.new(0.55, 0.16, 2.6), shaft.CFrame, Color3.new(1, 1, 1))
		extra.Parent = shaft
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 9
		light.Brightness = 2.5
		light.Parent = shaft
	elseif kind == "IceBall" then
		-- 얼음 덩이 두 개를 엇갈려 겹쳐 울퉁불퉁한 덩어리로 만듭니다
		shaft.Material = Enum.Material.Ice
		extra = effectPart(size * 0.95, shaft.CFrame, Color3.fromRGB(215, 245, 255))
		extra.Material = Enum.Material.Ice
		extra.Parent = shaft
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 14
		light.Brightness = 2.5
		light.Parent = shaft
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
	trail.Lifetime = if kind == "IceBall" then 0.45 elseif kind == "Shuriken" then 0.32 else 0.22
	trail.FaceCamera = true
	trail.LightEmission = 0.6
	trail.Parent = shaft
	arrows[id] = { part = shaft, pos = origin, vel = velocity, gravity = gravity, extra = extra, ice = kind == "IceBall", life = Config.ArrowLife + 0.5 }
end

function Effects.updateArrows(dt: number)
	for id, arrow in arrows do
		arrow.life -= dt
		arrow.vel -= Vector3.new(0, arrow.gravity * dt, 0)
		arrow.pos += arrow.vel * dt
		local cf = CFrame.lookAt(arrow.pos, arrow.pos + arrow.vel)
		if arrow.ice then
			cf *= CFrame.Angles(os.clock() * 4, os.clock() * 2.5, 0)
			arrow.extra.CFrame = cf * CFrame.Angles(rad(45), rad(45), 0)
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
	rig.swing = { kind = kind, start = os.clock(), time = math.max(0.3, math.min(duration, 0.6)) }
	if kind == "Dagger" then
		rig.daggerUntil = os.clock() + 1.5 -- 휘두른 뒤에도 잠시 칼을 들고 있습니다
	elseif kind == "Shoot" then
		rig.daggerUntil = 0
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		sound(if kind == "Shoot" or kind == "Throw" then "Shoot" elseif kind == "Charge" then "Dash" else "Swing", root.Position)
	end
	if kind:sub(1, 5) == "Sword" or kind:sub(1, 4) == "Stab" or kind == "Dagger" then
		local blade = model:FindFirstChild(if kind == "Dagger" then "DaggerBlade" else "Blade", true) :: BasePart?
		if blade then
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position, a1.Position = Vector3.new(0, 0, blade.Size.Z / 2), Vector3.new(0, 0, -blade.Size.Z / 2)
			a0.Parent, a1.Parent = blade, blade
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1 = a0, a1
			trail.Lifetime = 0.16
			trail.Transparency = NumberSequence.new(0.4, 1)
			trail.LightEmission = 0.8
			trail.Parent = blade
			for _, item in { a0, a1, trail } do
				Debris:AddItem(item, 0.45)
			end
		end
	end
end

handlers.Arrow = addArrow

function handlers.Explode(position: Vector3, radius: number)
	local ball = effectPart(Vector3.one * 2, CFrame.new(position), Color3.fromRGB(255, 150, 60))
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
			arrow.extra.CFrame = arrow.part.CFrame
		end
		Debris:AddItem(arrow.part, 4)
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

function handlers.Hit(model: Model?, amount: number, kind: string)
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local mine = model == player.Character
	sound(if kind == "Block" then "Block" elseif kind == "Head" or kind == "Back" then "Head" else "Hit", root.Position)
	if mine and kind ~= "Block" then
		CameraRig.shake(0.5)
	end
	local color = if kind == "Block" then Color3.fromRGB(170, 200, 255)
		elseif kind == "Head" or kind == "Back" then Color3.fromRGB(255, 210, 70)
		else Color3.fromRGB(255, 255, 255)
	local anchor = Instance.new("Attachment")
	anchor.Position = root.Position + Vector3.new(math.random() * 2 - 1, 2.5, math.random() * 2 - 1)
	anchor.Parent = Workspace.Terrain
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120, 40)
	gui.AlwaysOnTop = true
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextSize = if kind == "Head" or kind == "Back" or kind == "Heavy" then 30 else 23
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.3
	label.Text = (if kind == "Block" then "막음 " elseif kind == "Head" then "머리! " elseif kind == "Back" then "뒤치기! " else "") .. amount
	label.Parent = gui
	TweenService:Create(gui, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = Vector3.new(0, 2.5, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 0.8)

	local flash = Instance.new("Highlight")
	flash.FillColor = if kind == "Block" then Color3.fromRGB(120, 170, 255) else Color3.fromRGB(255, 70, 60)
	flash.FillTransparency = 0.45
	flash.OutlineTransparency = 1
	flash.DepthMode = Enum.HighlightDepthMode.Occluded
	flash.Adornee = model
	flash.Parent = folder
	Debris:AddItem(flash, 0.1)
	if Effects.onHit then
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
