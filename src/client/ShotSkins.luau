-- 전설 무기의 특별한 이펙트. 겉모습만 바뀌고 맞는 범위와 피해는 똑같습니다
-- 무기마다 어떤 이펙트를 쓰는지는 Items.luau의 Effect에 적습니다
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local ShotSkins = {}
local rgb, rad = Color3.fromRGB, math.rad
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local OUT = Enum.EasingDirection.Out
type Make = (size: Vector3, cf: CFrame, color: Color3) -> Part

local EFFECTS = {
	Inferno = { Main = rgb(255, 110, 30), Second = rgb(255, 215, 90), Texture = "fire_main.dds", Size = 1.3 }, -- 화염룡
	Storm = { Main = rgb(120, 190, 255), Second = rgb(255, 250, 190), Texture = "fire_sparks_main.dds", Size = 0.8 }, -- 번개
	Phoenix = { Main = rgb(255, 80, 40), Second = rgb(255, 205, 80), Texture = "fire_main.dds", Size = 1 }, -- 불사조
	Raven = { Main = rgb(50, 30, 75), Second = rgb(175, 90, 255), Texture = "smoke_main.dds", Size = 0.9 }, -- 까마귀
	Galaxy = { Main = rgb(150, 110, 255), Second = rgb(120, 230, 255), Texture = "sparkles_main.dds", Size = 0.6 }, -- 은하
	Kraken = { Main = rgb(40, 190, 170), Second = rgb(160, 90, 220), Texture = "sparkles_main.dds", Size = 0.7 }, -- 크라켄
	Idol = { Main = rgb(255, 90, 205), Second = rgb(95, 245, 255), Texture = "sparkles_main.dds", Size = 0.65 }, -- 콘서트 네온
}

function ShotSkins.get(effect: string?)
	return effect and EFFECTS[effect]
end

local function fade(part: Part, time: number, goal: { [string]: any })
	goal.Transparency = 1
	TweenService:Create(part, TweenInfo.new(time, Enum.EasingStyle.Quad, OUT), goal):Play()
	Debris:AddItem(part, time + 0.05)
end

-- 두 점 사이를 꺾이며 잇는 번개
local function bolt(make: Make, from: Vector3, to: Vector3, count: number, wild: number, width: number, color: Color3, time: number)
	local last = from
	for i = 1, count do
		local point = from:Lerp(to, i / count)
		if i < count then
			point += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * wild
		end
		local length = (point - last).Magnitude
		if length > 0.01 then
			local part = make(Vector3.new(width, width, length + width), CFrame.lookAt(last:Lerp(point, 0.5), point), color)
			fade(part, time, { Size = Vector3.new(width * 0.2, width * 0.2, length) })
		end
		last = point
	end
end

---------------------------------------------------------------- 날아가는 모습
-- 매 프레임 부를 함수를 돌려줍니다. 붙인 파트는 shaft와 함께 사라집니다
function ShotSkins.dress(shaft: Part, effect: string, make: Make): ({ Part }, (cf: CFrame) -> ())
	local info = EFFECTS[effect]
	local parts = {}
	local function add(size: Vector3, color: Color3, shape: Enum.PartType?): Part
		local part = make(size, shaft.CFrame, color)
		if shape then
			part.Shape = shape
		end
		part.Parent = shaft
		table.insert(parts, part)
		return part
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/" .. info.Texture
	emitter.Color = ColorSequence.new(info.Second, info.Main)
	emitter.Rate = 45
	emitter.Lifetime = NumberRange.new(0.25, 0.45)
	emitter.Speed = NumberRange.new(0, 1.5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.Size = NumberSequence.new(info.Size, 0)
	emitter.LightEmission = if effect == "Raven" then 0.2 else 0.9
	emitter.Parent = shaft

	if effect == "Inferno" then
		-- 구불구불 따라오는 용의 몸통과 뿔
		local body = {}
		for i = 1, 8 do
			body[i] = add(Vector3.one * (1.45 - i * 0.14), info.Main:Lerp(info.Second, i / 8), BALL)
		end
		local hornR, hornL = add(Vector3.new(0.2, 0.2, 1.1), info.Second), add(Vector3.new(0.2, 0.2, 1.1), info.Second)
		return parts, function(cf)
			local t = os.clock() * 15
			for i, part in body do
				local sway = math.min(1, i / 3) * 0.75
				part.CFrame = cf * CFrame.new(math.sin(t - i * 0.85) * sway, math.cos(t - i * 0.85) * sway * 0.6, i * 0.85)
			end
			hornR.CFrame = cf * CFrame.new(0.5, 0.75, 0.55) * CFrame.Angles(rad(30), rad(15), 0)
			hornL.CFrame = cf * CFrame.new(-0.5, 0.75, 0.55) * CFrame.Angles(rad(30), rad(-15), 0)
		end
	elseif effect == "Storm" then
		-- 계속 모양이 바뀌는 번개 꼬리
		local zigs, nextAt = {}, 0
		for i = 1, 7 do
			zigs[i] = add(Vector3.new(0.22, 0.22, 1.2), if i % 2 == 0 then info.Second else info.Main)
		end
		local offsets = table.create(8, Vector3.zero)
		return parts, function(cf)
			if os.clock() > nextAt then
				nextAt = os.clock() + 0.045
				for i = 2, 8 do
					offsets[i] = Vector3.new((math.random() - 0.5) * 1.7, (math.random() - 0.5) * 1.7, (i - 1) * 0.95)
				end
			end
			for i, part in zigs do
				local a, b = cf * offsets[i], cf * offsets[i + 1]
				part.Size = Vector3.new(0.22, 0.22, (b - a).Magnitude + 0.15)
				part.CFrame = CFrame.lookAt(a:Lerp(b, 0.5), b)
			end
		end
	elseif effect == "Phoenix" or effect == "Raven" then
		-- 날갯짓하는 새
		local big = if effect == "Phoenix" then 1.35 else 1
		local body = add(Vector3.new(0.5, 0.5, 1.5) * big, info.Main)
		local head = add(Vector3.one * 0.55 * big, info.Main, BALL)
		local tail = add(Vector3.new(0.7, 0.1, 1.2) * big, info.Second)
		local wings = {}
		for _, side in { 1, -1 } do
			table.insert(wings, { side = side, inner = add(Vector3.new(1.2, 0.1, 0.95) * big, info.Main), outer = add(Vector3.new(1.2, 0.08, 0.6) * big, info.Second) })
		end
		return parts, function(cf)
			local flap = math.sin(os.clock() * 24) * 38
			body.CFrame = cf
			head.CFrame = cf * CFrame.new(0, 0.2 * big, -0.85 * big)
			tail.CFrame = cf * CFrame.new(0, 0, 1.25 * big)
			for _, wing in wings do
				local side = wing.side
				local joint = cf * CFrame.Angles(0, 0, rad(side * flap))
				wing.inner.CFrame = joint * CFrame.new(side * 0.75 * big, 0, 0)
				wing.outer.CFrame = joint * CFrame.new(side * 1.3 * big, 0, 0) * CFrame.Angles(0, rad(side * -20), rad(side * flap * 0.6)) * CFrame.new(side * 0.55 * big, 0, 0.1)
			end
		end
	end
	-- 은하: 둘레를 도는 별
	local stars = {}
	for i = 1, 5 do
		stars[i] = add(Vector3.one * (if i % 2 == 0 then 0.42 else 0.28), if i % 2 == 0 then info.Second else rgb(255, 255, 255), BALL)
	end
	return parts, function(cf)
		for i, part in stars do
			part.CFrame = cf * CFrame.Angles(0, 0, os.clock() * 11 + i * math.pi * 0.4) * CFrame.new(0, 1.15, i * 0.3)
		end
	end
end

-- 던지거나 쏘는 순간 손앞에서 퍼지는 고리
function ShotSkins.muzzle(origin: Vector3, velocity: Vector3, effect: string, make: Make)
	local ring = make(Vector3.new(0.15, 0.8, 0.8), CFrame.lookAt(origin, origin + velocity) * CFrame.new(0, 0, -2) * CFrame.Angles(0, rad(90), 0), EFFECTS[effect].Second)
	ring.Shape = CYL
	ring.Transparency = 0.45
	fade(ring, 0.18, { Size = Vector3.new(0.1, 3, 3) })
end

---------------------------------------------------------------- 맞거나 터질 때
-- radius: 폭발이면 실제 폭발 크기, 그냥 맞은 것이면 없음
function ShotSkins.burst(position: Vector3, effect: string, make: Make, radius: number?)
	local info = EFFECTS[effect]
	local reach = radius or 3
	if effect == "Storm" then
		-- 하늘에서 내리꽂히는 번개
		bolt(make, position + Vector3.new(0, if radius then 38 else 16, 0), position, if radius then 9 else 5, 4, if radius then 0.8 else 0.4, info.Second, 0.28)
		for i = 1, if radius then 6 else 3 do
			local a = i / (if radius then 6 else 3) * math.pi * 2
			bolt(make, position, position + Vector3.new(math.cos(a), 0.15, math.sin(a)) * reach, 4, 1.6, 0.2, info.Main, 0.3)
		end
	elseif radius and (effect == "Inferno" or effect == "Phoenix") then
		-- 둥글게 솟는 불기둥
		for i = 1, 9 do
			local a = i / 9 * math.pi * 2
			local spot = position + Vector3.new(math.cos(a), 0, math.sin(a)) * reach * 0.6
			local pillar = make(Vector3.new(1.3, 1, 1.3), CFrame.new(spot) * CFrame.Angles(0, a, 0), if i % 2 == 0 then info.Main else info.Second)
			pillar.Transparency = 0.2
			fade(pillar, 0.42, { Size = Vector3.new(0.4, 7, 0.4), Position = spot + Vector3.new(0, 3, 0) })
		end
	else
		for i = 1, if radius then 14 else 7 do
			local dir = Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5) * reach * 1.6
			local spark = make(Vector3.new(0.3, 0.12, 0.9), CFrame.lookAt(position, position + dir + Vector3.new(0, 0.01, 0)), if i % 2 == 0 then info.Main else info.Second)
			fade(spark, 0.4, { Position = position + dir, Size = Vector3.one * 0.08 })
		end
	end
end

---------------------------------------------------------------- 전사의 칼바람
-- 칼이 내려오는 순간에 맞춰 앞쪽에 초승달 모양으로 퍼집니다
function ShotSkins.slash(root: BasePart, kind: string, effect: string, make: Make)
	local info = EFFECTS[effect]
	local tilt = if kind == "Sword3" then 90 elseif kind == "Sword2" then -14 else 14
	local base = root.CFrame * CFrame.Angles(0, 0, rad(tilt))
	for i = -4, 4 do
		local edge = 1 - math.abs(i) / 5.5
		local place = base * CFrame.Angles(0, rad(i * 12), 0)
		local part = make(Vector3.new(1.35, 0.16, 1.5 * edge), place * CFrame.new(0, 0, -5.4), if i % 2 == 0 then info.Main else info.Second)
		part.Transparency = 0.15
		fade(part, 0.28, { CFrame = place * CFrame.new(0, 0, -8), Size = Vector3.new(1.7, 0.05, 0.3) })
	end
	if effect == "Storm" then
		bolt(make, root.Position, (base * CFrame.new(0, 0, -8)).Position, 5, 2, 0.25, info.Second, 0.22)
	end
end

return ShotSkins
