-- 무기, 방패, 모자, 옷, 오라, 처치 연출 모형을 캐릭터에 입힙니다. 서버와 상점 입어보기가 같이 씁니다
local CollectionService = game:GetService("CollectionService")
local Attach = require(script.Parent.Attach)
local Items = require(script.Parent.Items)
local Cosmetics = {}

local rgb = Color3.fromRGB
local M = Enum.Material
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local LEATHER = rgb(85, 55, 35)
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- 원기둥을 세우는 회전
local SIDE_CYL = CFrame.Angles(0, math.rad(90), 0) -- 원기둥 앞뒤 축 정렬
local PARTICLE = "rbxasset://textures/particles/"

---------------------------------------------------------------- 효과
local STYLES = {
	Aurora = { Texture = "sparkles_main.dds", Colors = { rgb(90, 255, 190), rgb(90, 190, 255), rgb(200, 110, 255) }, Rate = 16, Size = 0.55, Life = 1.1, Rise = 1.6 },
	Fire = { Texture = "fire_main.dds", Colors = { rgb(255, 210, 90), rgb(255, 90, 30), rgb(90, 20, 20) }, Rate = 22, Size = 1, Life = 0.7, Rise = 3 },
	Thunder = { Texture = "fire_sparks_main.dds", Colors = { rgb(255, 255, 220), rgb(255, 235, 90), rgb(120, 160, 255) }, Rate = 24, Size = 0.8, Life = 0.3, Rise = 4 },
	Dark = { Texture = "smoke_main.dds", Colors = { rgb(150, 60, 255), rgb(60, 20, 100), rgb(15, 10, 25) }, Rate = 14, Size = 1.1, Life = 1, Rise = 1 },
	Galaxy = { Texture = "sparkles_main.dds", Colors = { rgb(255, 255, 255), rgb(150, 110, 255), rgb(60, 200, 255) }, Rate = 26, Size = 0.5, Life = 1.4, Rise = 0.3 },
	Blossom = { Texture = "smoke_main.dds", Colors = { rgb(255, 225, 235), rgb(255, 165, 200), rgb(240, 110, 160) }, Rate = 14, Size = 0.32, Life = 1.6, Rise = -1.4 },
	Ocean = { Texture = "sparkles_main.dds", Colors = { rgb(235, 255, 255), rgb(90, 200, 255), rgb(30, 100, 220) }, Rate = 18, Size = 0.6, Life = 0.9, Rise = -2.5 },
	Star = { Texture = "sparkles_main.dds", Colors = { rgb(255, 255, 240), rgb(255, 225, 130), rgb(170, 150, 255) }, Rate = 10, Size = 0.4, Life = 1.2, Rise = 0.6 },
}

local function gradient(colors: { Color3 }): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, colors[1]), ColorSequenceKeypoint.new(0.5, colors[2]), ColorSequenceKeypoint.new(1, colors[3]),
	})
end

function Cosmetics.colors(styleName: string): { Color3 }?
	local style = STYLES[styleName]
	return style and style.Colors
end

local function emit(part: BasePart, styleName: string?, power: number)
	local style = styleName and STYLES[styleName]
	if not style then
		return
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = PARTICLE .. style.Texture
	emitter.Color = gradient(style.Colors)
	emitter.Rate = style.Rate * power
	emitter.Lifetime = NumberRange.new(style.Life * 0.7, style.Life)
	emitter.Speed = NumberRange.new(0.2, 0.8)
	emitter.Acceleration = Vector3.new(0, style.Rise, 0)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, style.Size), NumberSequenceKeypoint.new(1, 0) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	emitter.LightEmission = if styleName == "Dark" or styleName == "Blossom" then 0.2 else 0.9
	emitter.Parent = part
end

local function flow(part: BasePart, styleName: string?)
	if styleName == "Aurora" or styleName == "Galaxy" then
		part:SetAttribute("Hue", if styleName == "Galaxy" then 0.7 else 0.58)
		CollectionService:AddTag(part, "Aurora")
	end
end

local function limbOf(model: Model, ...: string): BasePart?
	for _, name in { ... } do
		local limb = model:FindFirstChild(name)
		if limb and limb:IsA("BasePart") then
			return limb
		end
	end
	return nil
end

---------------------------------------------------------------- 무기와 방패
local function equipWeapon(holder: Model, model: Model, class: string, look)
	local right, left = limbOf(model, "RightHand", "Right Arm"), limbOf(model, "LeftHand", "Left Arm")
	if not right or not left then
		return
	end
	local palm = if right.Name == "Right Arm" then CFrame.new(0, -0.85, 0) else CFrame.identity
	local function add(limb, name, size, offset, color, material, shape): Part
		return Attach(holder, limb, name, size, palm * offset, color, material, shape)
	end
	local item = Items.weapon(class, look.Weapon)
	local blade, accent, body, style = item.Blade, item.Accent, item.Body, item.Style
	local shine = item.Material or M.Metal
	local fancy = style ~= nil
	local form = item.Form

	local function stripes(limb, width: number, from: number, to: number, count: number)
		if form == "Stripe" then
			for i = 0, count - 1 do
				add(limb, "Stripe", Vector3.new(0.2, width, 0.22), CFrame.new(0, 0, from + (to - from) * i / (count - 1)) * CFrame.Angles(math.rad(25), 0, 0), accent, M.SmoothPlastic)
			end
		end
	end

	if class == "Warrior" then
		if form == "Glowstick" then
			-- 콘서트 응원 형광봉: 검은 손잡이 + 네온 야광 기둥 + 꼭대기 별 응원 구슬
			add(right, "Handle", Vector3.new(1.3, 0.36, 0.36), CFrame.new(0, 0, 0) * SIDE_CYL, body, M.SmoothPlastic, CYL)
			add(right, "Guard", Vector3.new(0.22, 0.85, 0.85), CFrame.new(0, 0, -0.7) * SIDE_CYL, accent, M.Neon, CYL)
			local tube = add(right, "Blade", Vector3.new(4.8, 0.56, 0.56), CFrame.new(0, 0, -3.2) * SIDE_CYL, blade, M.Neon, CYL)
			local heart = add(right, "Tip", Vector3.one * 1.15, CFrame.new(0, 0, -5.8), accent, M.Neon, BALL)
			for i = 0, 4 do
				local a = math.rad(i * 72)
				add(right, "StarRay", Vector3.new(0.22, 0.9, 0.34), CFrame.new(0, math.cos(a) * 0.55, -5.8 + math.sin(a) * 0.55) * CFrame.Angles(a, 0, 0), blade, M.Neon)
			end
			flow(tube, style)
			emit(tube, style, 1.5)
			emit(heart, "Star", 1.2)
		elseif form == "Fish" then
			-- 거대 냉동 참치: 꼬리를 잡고 통통한 참치 몸통으로 후려침
			add(right, "Handle", Vector3.new(0.3, 0.34, 1.3), CFrame.new(0, 0, -0.1), body, M.SmoothPlastic)
			for _, side in { 1, -1 } do
				add(right, "TailFin", Vector3.new(0.14, 0.95, 0.8), CFrame.new(0, side * 0.45, 0.55) * CFrame.Angles(math.rad(side * -32), 0, 0), body, M.SmoothPlastic)
			end
			local belly = add(right, "Blade", Vector3.new(0.75, 1.35, 4.4), CFrame.new(0, 0, -2.9), blade, M.SmoothPlastic)
			add(right, "FishBack", Vector3.new(0.78, 0.55, 4.2), CFrame.new(0, 0.48, -2.9), body, M.SmoothPlastic)
			add(right, "FishBelly", Vector3.new(0.72, 0.45, 3.9), CFrame.new(0, -0.48, -2.85), accent, M.SmoothPlastic)
			add(right, "Tip", Vector3.new(0.62, 0.85, 1.1), CFrame.new(0, -0.05, -5.4), blade, M.SmoothPlastic)
			add(right, "DorsalFin", Vector3.new(0.14, 0.85, 1.3), CFrame.new(0, 0.95, -2.7) * CFrame.Angles(math.rad(-20), 0, 0), body, M.SmoothPlastic)
			for _, side in { 1, -1 } do
				add(right, "EyeWhite", Vector3.one * 0.32, CFrame.new(side * 0.32, 0.15, -4.95), Color3.new(1, 1, 1), M.SmoothPlastic, BALL)
				add(right, "EyePupil", Vector3.one * 0.18, CFrame.new(side * 0.41, 0.15, -5.02), Color3.new(0.08, 0.08, 0.1), M.SmoothPlastic, BALL)
			end
			emit(belly, style, 1.2)
		elseif form == "ToyHammer" then
			-- 노란 뿅망치: 빨간 플라스틱 막대 + 거대한 노란 주름 망치 머리
			add(right, "Handle", Vector3.new(4.2, 0.34, 0.34), CFrame.new(0, 0, -1.7) * SIDE_CYL, body, M.SmoothPlastic, CYL)
			local head = add(right, "Blade", Vector3.new(2.5, 1.55, 1.55), CFrame.new(0, 0, -4.3) * UPRIGHT, blade, M.SmoothPlastic, CYL)
			for _, side in { 1, -1 } do
				add(right, "HammerBellow", Vector3.new(0.28, 1.72, 1.72), CFrame.new(0, side * 0.95, -4.3) * UPRIGHT, accent, M.SmoothPlastic, CYL)
				add(right, "Tip", Vector3.new(0.22, 1.45, 1.45), CFrame.new(0, side * 1.32, -4.3) * UPRIGHT, blade, M.SmoothPlastic, CYL)
			end
			emit(head, "Star", 0.6)
		else
			local long = if form == "Katana" then 6.2 elseif fancy then 5.8 else 5.4
			local width = if form == "Katana" then 0.36 elseif form == "Great" then 0.95 elseif fancy then 0.75 else 0.62
			add(right, "Handle", Vector3.new(0.25, 0.25, 1.1), CFrame.new(0, 0, 0), LEATHER, M.Fabric)
			add(right, "Guard", if form == "Katana" then Vector3.new(0.8, 0.8, 0.16) else Vector3.new(0.3, 1.3, 0.25), CFrame.new(0, 0, -0.6), accent, M.Metal)
			local main = add(right, "Blade", Vector3.new(0.14, width, long), CFrame.new(0, 0, -0.7 - long / 2), blade, shine)
			local tip = add(right, "Tip", Vector3.new(0.14, width * 0.7, 0.5), CFrame.new(0, 0, -0.9 - long), blade, shine)
			stripes(right, 0.67, -1.2, -0.4 - long, 5)
			if form == "Great" then
				for i = 0, 5 do
					local side = if i % 2 == 0 then 1 else -1
					add(right, "Shard", Vector3.new(0.14, 0.34, 0.34), CFrame.new(0, side * 0.85, -1.6 - i * 0.8) * CFrame.Angles(math.rad(45), 0, 0), accent, M.Neon)
				end
			end
			if fancy and form ~= "Katana" then
				for _, side in { 1, -1 } do
					add(right, "GuardWing", Vector3.new(0.24, 0.8, 0.3), CFrame.new(0, side * 0.85, -0.85) * CFrame.Angles(math.rad(side * 40), 0, 0), accent, M.Metal)
				end
				add(right, "Gem", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 0, -0.6), blade, M.Neon, BALL)
			end
			flow(main, style)
			flow(tip, style)
			emit(main, style, 1.4)
		end

		local shield = look.Shield and Items.ById[look.Shield]
		local shieldShape = shield and shield.Shape
		if shieldShape == "StopSign" then
			-- 정지(STOP) 교통 표지판 방패
			local plate = add(left, "Shield", Vector3.new(0.26, 2.9, 2.9), CFrame.new(-0.62, 0.4, 0), shield.Body, M.Metal, CYL)
			add(left, "ShieldRim", Vector3.new(0.2, 3.15, 3.15), CFrame.new(-0.56, 0.4, 0), shield.Accent, M.SmoothPlastic, CYL)
			add(left, "ShieldBar", Vector3.new(0.32, 0.62, 2.1), CFrame.new(-0.68, 0.4, 0), shield.Accent, M.Neon)
			add(left, "ShieldPole", Vector3.new(0.18, 3.8, 0.18), CFrame.new(-0.45, 0.1, 0), rgb(150, 155, 165), M.Metal)
			emit(plate, shield.Style, 0.7)
		elseif shieldShape == "Tambourine" then
			-- 네온 콘서트 탬버린 방패
			local plate = add(left, "Shield", Vector3.new(0.3, 2.8, 2.8), CFrame.new(-0.62, 0.4, 0), shield.Body, M.Neon, CYL)
			plate.Transparency = 0.25
			for i = 0, 7 do
				local a = math.rad(i * 45)
				add(left, "ShieldBell", Vector3.new(0.38, 0.55, 0.55), CFrame.new(-0.65, 0.4 + math.cos(a) * 1.42, math.sin(a) * 1.42), shield.Accent, M.Metal, CYL)
			end
			flow(plate, shield.Style)
			emit(plate, shield.Style, 1.0)
		elseif shieldShape == "Pan" then
			-- 무쇠 계란후라이 프라이팬 방패
			add(left, "Shield", Vector3.new(0.28, 2.8, 2.8), CFrame.new(-0.62, 0.5, 0), shield.Body, M.Metal, CYL)
			add(left, "ShieldHandle", Vector3.new(0.24, 1.8, 0.36), CFrame.new(-0.58, -1.5, 0), shield.Body, M.Metal)
			add(left, "ShieldEggWhite", Vector3.new(0.34, 1.3, 1.45), CFrame.new(-0.72, 0.55, 0.1), Color3.new(0.97, 0.97, 0.98), M.SmoothPlastic, CYL)
			add(left, "ShieldEggYolk", Vector3.one * 0.62, CFrame.new(-0.82, 0.55, 0.15), shield.Accent, M.SmoothPlastic, BALL)
		else
			local face, rim = body, accent
			local surface, shieldStyle = M.Wood, nil
			if shield and shield.Slot == "Shield" then
				face, rim, surface, shieldStyle = shield.Body, shield.Accent, shield.Material or M.Metal, shield.Style
			end
			local plate = add(left, "Shield", Vector3.new(0.3, 3, 2.4), CFrame.new(-0.6, 0.4, 0), face, surface)
			add(left, "ShieldRim", Vector3.new(0.2, 3.3, 2.7), CFrame.new(-0.52, 0.4, 0), rim, M.Metal)
			add(left, "ShieldBoss", Vector3.new(0.35, 0.9, 0.9), CFrame.new(-0.8, 0.4, 0), rim, if shieldStyle then M.Neon else M.Metal, CYL)
			if shieldStyle then
				for _, side in { 1, -1 } do
					add(left, "ShieldHorn", Vector3.new(0.25, 1.1, 0.35), CFrame.new(-0.6, 2.2, side * 1.1) * CFrame.Angles(math.rad(side * -25), 0, 0), rim, M.Metal)
				end
				flow(plate, shieldStyle)
				emit(plate, shieldStyle, 0.8)
			end
		end
	elseif class == "Archer" then
		if form == "Slingshot" then
			-- 참나무 Y자 고무줄 새총
			add(left, "BowGrip", Vector3.new(0.34, 0.38, 1.5), CFrame.new(0, -0.1, 0), body, M.Wood)
			for _, side in { 1, -1 } do
				add(left, "Limb", Vector3.new(0.28, 0.32, 1.6), CFrame.new(0, 0.15, side * 0.85) * CFrame.Angles(math.rad(side * -32), 0, 0), body, M.Wood)
				add(left, "LimbTip", Vector3.new(0.34, 0.34, 0.4), CFrame.new(0, 0.45, side * 1.55), accent, M.Fabric)
			end
			add(left, "String", Vector3.new(0.09, 0.09, 3.1), CFrame.new(0, 0.88, 0), accent, M.Fabric)
		elseif form == "Guitar" then
			-- 네온 V자 일렉기타 활
			add(left, "BowGrip", Vector3.new(0.28, 0.45, 3.6), CFrame.new(0, -0.1, 0), body, M.Metal)
			for _, side in { 1, -1 } do
				local wing = add(left, "Limb", Vector3.new(0.24, 0.75, 2.1), CFrame.new(0, 0.2, side * 1.25) * CFrame.Angles(math.rad(side * -28), 0, 0), blade, M.Neon)
				local tip = add(left, "LimbTip", Vector3.new(0.2, 0.45, 0.9), CFrame.new(0, 0.55, side * 2.25) * CFrame.Angles(math.rad(side * -40), 0, 0), accent, M.Neon)
				flow(wing, style)
				emit(tip, style, 0.9)
			end
			add(left, "String", Vector3.new(0.07, 0.07, 4.7), CFrame.new(0, 0.88, 0), accent, M.Neon)
		else
			local wood = item.Material or M.Wood
			add(left, "BowGrip", Vector3.new(0.28, 0.35, 1.1), CFrame.new(0, 0, 0), accent, M.Fabric)
			for _, side in { 1, -1 } do
				local limb = add(left, "Limb", Vector3.new(0.2, 0.25, 1.4), CFrame.new(0, 0.15, side * 1.15) * CFrame.Angles(math.rad(side * -15), 0, 0), body, wood)
				local tip = add(left, "LimbTip", Vector3.new(0.16, 0.2, 1), CFrame.new(0, 0.6, side * 2.15) * CFrame.Angles(math.rad(side * -35), 0, 0), body, wood)
				if form == "Wing" or form == "HeartBow" then
					for i = 0, 3 do
						add(left, "Feather", Vector3.new(0.1, 1.2 - i * 0.2, 0.3), CFrame.new(0, -0.35 + i * 0.2, side * (0.95 + i * 0.42)) * CFrame.Angles(math.rad(side * (30 + i * 8)), 0, 0), accent, if style == "Galaxy" then M.Neon else M.Fabric)
					end
					if form == "HeartBow" then
						add(left, "HeartGem", Vector3.one * 0.55, CFrame.new(0, -0.2, side * 0.55), blade, M.Neon, BALL)
					end
				elseif form == "Stripe" then
					for i = 0, 2 do
						add(left, "Stripe", Vector3.new(0.26, 0.32, 0.18), CFrame.new(0, 0.1 + i * 0.14, side * (0.8 + i * 0.45)) * CFrame.Angles(math.rad(side * -18), 0, 0), accent, M.SmoothPlastic)
					end
				elseif fancy then
					add(left, "Limb", Vector3.new(0.14, 0.9, 0.25), CFrame.new(0, -0.35, side * 1.5) * CFrame.Angles(math.rad(side * 35), 0, 0), accent, M.Metal)
				end
				flow(limb, style)
				flow(tip, style)
				emit(limb, style, 0.8)
			end
			add(left, "String", Vector3.new(0.05, 0.05, 5), CFrame.new(0, 0.88, 0), Color3.new(1, 1, 1), if fancy then M.Neon else M.SmoothPlastic)
		end
	elseif class == "Rogue" then
		if form == "Stone" then
			-- 오른손은 나무 자루에 묶은 뾰족 부싯돌, 왼손은 묵직한 짱돌!
			add(right, "Handle", Vector3.new(0.28, 0.28, 1.1), CFrame.new(0, 0, -0.1), body, M.Wood)
			add(right, "Blade", Vector3.new(0.55, 0.7, 1.45), CFrame.new(0, 0, -1.25) * CFrame.Angles(math.rad(12), math.rad(18), 0), blade, M.Slate)
			local rock = add(left, "Blade", Vector3.new(1.05, 0.9, 1.15), CFrame.new(0, 0, -0.65) * CFrame.Angles(math.rad(25), math.rad(35), 0), blade, M.Slate)
			add(left, "RockBump", Vector3.new(0.85, 1.05, 0.85), CFrame.new(0.1, 0.1, -0.75) * CFrame.Angles(math.rad(-20), 0, math.rad(30)), blade:Lerp(Color3.new(), 0.15), M.Slate)
			rock.Name = "StoneGrip"
		elseif form == "Chef" then
			-- 오른손은 싱싱한 통당근 단검, 왼손은 페퍼로니 피자 조각!
			add(right, "Handle", Vector3.new(0.7, 0.26, 0.26), CFrame.new(0, 0, 0.25) * SIDE_CYL, body, M.SmoothPlastic, CYL)
			add(right, "Blade", Vector3.new(2.1, 0.52, 0.52), CFrame.new(0, 0, -1.1) * SIDE_CYL, blade, M.SmoothPlastic, CYL)
			add(left, "PizzaSlice", Vector3.new(1.35, 0.18, 1.65), CFrame.new(0, 0, -0.9), rgb(255, 205, 85), M.SmoothPlastic)
			add(left, "PizzaCrust", Vector3.new(1.45, 0.3, 0.35), CFrame.new(0, 0.05, -0.1), rgb(205, 135, 65), M.SmoothPlastic)
			for _, spot in { Vector3.new(-0.28, 0.12, -0.7), Vector3.new(0.28, 0.12, -0.85), Vector3.new(0, 0.12, -1.25) } do
				add(left, "Pepperoni", Vector3.new(0.08, 0.36, 0.36), CFrame.new(spot) * UPRIGHT, accent, M.SmoothPlastic, CYL)
			end
		elseif form == "Card" then
			-- 양손에 쥔 네온 트럼프 카드
			for _, limb in { right, left } do
				local card = add(limb, "Blade", Vector3.new(0.08, 1.05, 1.55), CFrame.new(0, 0, -0.85), blade, M.Neon)
				add(limb, "CardPip", Vector3.new(0.11, 0.42, 0.42), CFrame.new(0, 0, -0.85) * CFrame.Angles(math.rad(45), 0, 0), accent, M.Neon)
				flow(card, style)
				emit(card, style, 0.9)
			end
		else
			for _, limb in { right, left } do
				add(limb, "Handle", Vector3.new(0.25, 0.25, 0.8), CFrame.new(0, 0, 0), body, M.Fabric)
				add(limb, "Guard", Vector3.new(0.25, 0.8, 0.2), CFrame.new(0, 0, -0.45), accent, M.Metal)
				local main = add(limb, "Blade", Vector3.new(0.12, 0.4, if fancy then 2.4 else 1.9), CFrame.new(0, 0, if fancy then -1.7 else -1.45), blade, shine)
				stripes(limb, 0.45, -0.8, -2, 3)
				if form == "Sickle" then
					for i = 0, 2 do
						add(limb, "Hook", Vector3.new(0.12, 0.34 - i * 0.07, 0.8), CFrame.new(0, 0.18 + i * 0.42, -2.95 - i * 0.12) * CFrame.Angles(math.rad(40 + i * 28), 0, 0), blade, shine)
					end
				elseif fancy then
					add(limb, "Barb", Vector3.new(0.12, 0.7, 0.3), CFrame.new(0, 0.3, -1) * CFrame.Angles(math.rad(40), 0, 0), blade, shine)
				end
				flow(main, style)
				emit(main, style, 0.8)
			end
		end
	elseif class == "Mage" then
		if form == "Boba" then
			-- 흑당 버블티 빨대 지팡이: 분홍 큰 빨대 + 밀크티 컵 + 타피오카 펄
			add(right, "Staff", Vector3.new(5.2, 0.36, 0.36), CFrame.new(0, 0, -0.7) * SIDE_CYL, accent, M.SmoothPlastic, CYL)
			local cup = add(right, "StaffRing", Vector3.new(1.5, 1.35, 1.35), CFrame.new(0, 0, -3.7) * SIDE_CYL, body, M.Glass, CYL)
			cup.Transparency = 0.2
			add(right, "CupLid", Vector3.new(0.2, 1.5, 1.5), CFrame.new(0, 0, -4.45) * SIDE_CYL, Color3.new(0.96, 0.96, 0.98), M.SmoothPlastic, CYL)
			for i = 0, 4 do
				local a = math.rad(i * 72)
				add(right, "Orb", Vector3.one * 0.42, CFrame.new(math.cos(a) * 0.34, math.sin(a) * 0.34, -3.4 - (i % 2) * 0.35), blade, M.SmoothPlastic, BALL)
			end
		elseif form == "StarWand" then
			-- 마법소녀 별 요술봉: 분홍 봉 + 하얀 천사 날개 + 황금 별
			add(right, "Staff", Vector3.new(5.0, 0.28, 0.28), CFrame.new(0, 0, -0.6) * SIDE_CYL, body, M.SmoothPlastic, CYL)
			for _, side in { 1, -1 } do
				add(right, "StaffWing", Vector3.new(0.16, 1.25, 0.55), CFrame.new(0, side * 0.75, -3.2) * CFrame.Angles(math.rad(side * 28), 0, 0), accent, M.SmoothPlastic)
			end
			local star = add(right, "Orb", Vector3.one * 1.15, CFrame.new(0, 0, -3.95), blade, M.Neon, BALL)
			for i = 0, 4 do
				local a = math.rad(i * 72)
				add(right, "StarTip", Vector3.new(0.24, 0.85, 0.45), CFrame.new(0, math.cos(a) * 0.65, -3.95 + math.sin(a) * 0.65) * CFrame.Angles(a, 0, 0), blade, M.Neon)
			end
			emit(star, style, 1.4)
		elseif form == "Traffic" then
			-- 뽑아 온 3색 신호등 기둥
			add(right, "Staff", Vector3.new(5.0, 0.32, 0.32), CFrame.new(0, 0, -0.5) * SIDE_CYL, rgb(140, 145, 155), M.Metal, CYL)
			add(right, "StaffRing", Vector3.new(0.75, 0.9, 2.35), CFrame.new(0, 0, -3.8), body, M.Metal)
			for i, col in { rgb(255, 65, 65), rgb(255, 215, 60), rgb(70, 235, 110) } do
				add(right, if i == 1 then "Orb" else "SignalLamp", Vector3.one * 0.56, CFrame.new(0, 0.32, -2.95 - (i - 1) * 0.75), col, M.Neon, BALL)
			end
		else
			add(right, "Staff", Vector3.new(0.28, 0.28, 5.4), CFrame.new(0, 0, -0.6), body, M.Wood)
			add(right, "StaffRing", Vector3.new(0.35, 1.1, 0.35), CFrame.new(0, 0, -3.1), accent, M.Metal)
			local orbSize = if fancy then 1.3 else 1
			local orb = add(right, "Orb", Vector3.one * orbSize, CFrame.new(0, 0, -3.9), blade, M.Neon, BALL)
			stripes(right, 0.34, -2.4, 1.6, 5)
			if form == "Ring" or form == "Petal" then
				local count = if form == "Ring" then 8 else 5
				for i = 0, count - 1 do
					local turn = CFrame.new(0, 0, -3.9) * CFrame.Angles(0, 0, math.rad(i * 360 / count))
					if form == "Ring" then
						add(right, "RingStar", Vector3.one * (if i % 2 == 0 then 0.34 else 0.22), turn * CFrame.new(0, 1.15, 0), accent, M.Neon, BALL)
					else
						add(right, "Petal", Vector3.new(0.75, 0.95, 0.16), turn * CFrame.new(0, 0.8, 0.25) * CFrame.Angles(math.rad(25), 0, 0), accent, M.SmoothPlastic)
					end
				end
			elseif form == "Dragon" then
				for _, side in { 1, -1 } do
					add(right, "Jaw", Vector3.new(0.3, 0.3, 1.5), CFrame.new(0, side * 0.75, -3.8) * CFrame.Angles(math.rad(side * -18), 0, 0), accent, M.Metal)
					add(right, "Fang", Vector3.new(0.16, 0.5, 0.2), CFrame.new(0, side * 0.62, -4.6), rgb(255, 240, 215), M.SmoothPlastic)
					add(right, "Horn", Vector3.new(0.2, 0.2, 1.4), CFrame.new(side * 0.6, 0.55, -2.7) * CFrame.Angles(math.rad(35), math.rad(side * -25), 0), accent, M.Metal)
				end
			elseif form == "Bolt" then
				for _, side in { 1, -1 } do
					add(right, "Bolt", Vector3.new(0.16, 0.24, 1.1), CFrame.new(0, side * 0.8, -3.4) * CFrame.Angles(math.rad(side * 35), 0, 0), accent, M.Neon)
					add(right, "Bolt", Vector3.new(0.16, 0.24, 0.9), CFrame.new(0, side * 0.8, -4.2) * CFrame.Angles(math.rad(side * -40), 0, 0), accent, M.Neon)
					add(right, "Bolt", Vector3.new(0.16, 0.24, 1.1), CFrame.new(0, side * 0.8, -5) * CFrame.Angles(math.rad(side * 35), 0, 0), accent, M.Neon)
				end
			elseif fancy then
				for i = 0, 2 do
					local turn = CFrame.Angles(0, 0, math.rad(i * 120))
					add(right, "Claw", Vector3.new(0.18, 0.25, 1.5), turn * CFrame.new(0, 0.85, -3.8) * CFrame.Angles(math.rad(-15), 0, 0), accent, M.Metal)
				end
			end
			flow(orb, style)
			emit(orb, style, 1.4)
		end
	elseif class == "Pirate" then
		if form == "Banana" then
			-- 오른손은 껍질 벗긴 큰 바나나, 왼손은 바나나 권총!
			for i = 0, 4 do
				local bend = math.rad(-8 + i * 11)
				add(right, if i == 2 then "Blade" else "Peel", Vector3.new(0.62 - math.abs(i - 1.5) * 0.07, 0.66 - math.abs(i - 1.5) * 0.07, 1.05), CFrame.new(0, i * i * 0.085, -0.1 - i * 0.86) * CFrame.Angles(bend, 0, 0), if i < 2 then blade else body, M.SmoothPlastic)
			end
			add(right, "Stem", Vector3.new(0.24, 0.24, 0.5), CFrame.new(0, 0.1, 0.62), accent, M.SmoothPlastic)
			for _, side in { 1, -1 } do
				add(right, "PeelFlap", Vector3.new(0.1, 0.5, 1.1), CFrame.new(side * 0.5, -0.1, -1.05) * CFrame.Angles(0, math.rad(side * 38), 0), blade, M.SmoothPlastic)
			end
			add(left, "GunGrip", Vector3.new(0.44, 0.46, 1), CFrame.new(0, 0.1, 0.15) * CFrame.Angles(math.rad(-16), 0, 0), blade, M.SmoothPlastic)
			add(left, "GunFrame", Vector3.new(0.5, 1.1, 0.5), CFrame.new(0, -0.55, -0.38) * CFrame.Angles(math.rad(-8), 0, 0), blade, M.SmoothPlastic)
			add(left, "GunBarrel", Vector3.new(0.42, 1.1, 0.42), CFrame.new(0, -1.5, -0.36) * CFrame.Angles(math.rad(8), 0, 0), blade, M.SmoothPlastic)
			add(left, "Muzzle", Vector3.new(0.28, 0.32, 0.28), CFrame.new(0, -2.14, -0.26) * CFrame.Angles(math.rad(14), 0, 0), accent, M.SmoothPlastic)
		elseif form == "Anchor" then
			-- 오른손은 통째로 뽑아 온 닻, 왼손은 꼬마 대포
			add(right, "Handle", Vector3.new(0.34, 0.34, 1.2), CFrame.new(0, 0, 0), accent, M.Fabric)
			add(right, "Blade", Vector3.new(0.34, 0.42, 3.6), CFrame.new(0, 0, -2.2), blade, M.Metal)
			add(right, "AnchorBar", Vector3.new(0.34, 1.9, 0.34), CFrame.new(0, 0, -1), body, M.Wood)
			add(right, "AnchorRing", Vector3.one * 0.5, CFrame.new(0, 0, 0.75), accent, M.Metal, BALL)
			for _, side in { 1, -1 } do
				add(right, "AnchorArm", Vector3.new(0.36, 1.35, 0.42), CFrame.new(0, side * 0.62, -3.85) * CFrame.Angles(math.rad(side * 28), 0, 0), blade, M.Metal)
				add(right, "AnchorTip", Vector3.new(0.5, 0.42, 0.9), CFrame.new(0, side * 1.28, -3.35) * CFrame.Angles(math.rad(side * 18), 0, 0), accent, M.Metal)
			end
			add(left, "GunGrip", Vector3.new(0.36, 0.46, 0.95), CFrame.new(0, 0.12, 0.2) * CFrame.Angles(math.rad(-16), 0, 0), accent, M.Wood)
			add(left, "GunBarrel", Vector3.new(1.9, 0.86, 0.86), CFrame.new(0, -0.95, -0.5) * UPRIGHT, body, M.Metal, CYL)
			for _, y in { -0.2, -1.1 } do
				add(left, "GunBand", Vector3.new(0.18, 0.98, 0.98), CFrame.new(0, y, -0.5) * UPRIGHT, accent, M.Metal, CYL)
			end
			add(left, "Muzzle", Vector3.new(0.3, 1.08, 1.08), CFrame.new(0, -1.95, -0.5) * UPRIGHT, body, M.Metal, CYL)
			add(left, "GunHole", Vector3.new(0.06, 0.66, 0.66), CFrame.new(0, -2.12, -0.5) * UPRIGHT, rgb(12, 12, 16), M.SmoothPlastic, CYL)
		else
			-- 오른손: 끝이 휘어 올라간 넓은 해적칼
			add(right, "Handle", Vector3.new(0.28, 0.3, 0.95), CFrame.new(0, 0, 0), body, M.Wood)
			add(right, "Pommel", Vector3.one * 0.4, CFrame.new(0, 0, 0.55), accent, M.Metal, BALL)
			add(right, "Guard", Vector3.new(0.5, 1, 0.2), CFrame.new(0, 0, -0.52), accent, M.Metal)
			add(right, "GuardBow", Vector3.new(0.2, 0.16, 1.1), CFrame.new(0, -0.45, 0), accent, M.Metal)
			local main = add(right, "Blade", Vector3.new(0.14, 0.6, 2.3), CFrame.new(0, 0, -1.75), blade, shine)
			add(right, "BladeCurve", Vector3.new(0.14, 0.7, 1.15), CFrame.new(0, 0.1, -3.2) * CFrame.Angles(math.rad(12), 0, 0), blade, shine)
			add(right, "BladeTip", Vector3.new(0.13, 0.46, 1), CFrame.new(0, 0.44, -4) * CFrame.Angles(math.rad(32), 0, 0), blade, shine)
			stripes(right, 0.66, -0.9, -3.4, 4)
			if form == "Kraken" then
				-- 칼등을 감은 문어 다리와 빨판
				for i = 0, 6 do
					local a = i * 0.95
					add(right, "Tentacle", Vector3.one * (0.5 - i * 0.035), CFrame.new(math.cos(a) * 0.24, math.sin(a) * 0.42, -0.9 - i * 0.42), accent, M.SmoothPlastic, BALL)
					add(right, "Sucker", Vector3.one * 0.17, CFrame.new(math.cos(a) * 0.45, math.sin(a) * 0.66, -0.9 - i * 0.42), rgb(255, 190, 220), M.Neon, BALL)
				end
			end
			flow(main, style)
			emit(main, style, 0.9)
			-- 왼손: 리볼버. 팔을 앞으로 뻗으면 총구(-Y)가 앞을 봅니다
			local dark = blade:Lerp(Color3.new(), 0.55)
			add(left, "GunGrip", Vector3.new(0.32, 0.46, 0.95), CFrame.new(0, 0.12, 0.2) * CFrame.Angles(math.rad(-16), 0, 0), body, M.Wood)
			add(left, "GunFrame", Vector3.new(0.34, 1, 0.5), CFrame.new(0, -0.45, -0.36), dark, M.Metal)
			add(left, "GunDrum", Vector3.new(0.62, 0.66, 0.66), CFrame.new(0, -0.5, -0.36) * UPRIGHT, blade, M.Metal, CYL)
			add(left, "GunBarrel", Vector3.new(1.5, 0.3, 0.3), CFrame.new(0, -1.6, -0.46) * UPRIGHT, dark, M.Metal, CYL)
			add(left, "GunBand", Vector3.new(0.16, 0.4, 0.4), CFrame.new(0, -1.2, -0.46) * UPRIGHT, accent, M.Metal, CYL)
			add(left, "Muzzle", Vector3.new(0.18, 0.42, 0.42), CFrame.new(0, -2.32, -0.46) * UPRIGHT, accent, M.Metal, CYL)
			add(left, "GunHammer", Vector3.new(0.14, 0.34, 0.3), CFrame.new(0, 0.1, -0.66) * CFrame.Angles(math.rad(-25), 0, 0), accent, M.Metal)
		end
	end
end

---------------------------------------------------------------- 둥근 장식과 리본 (귀여운 모자와 옷에서 같이 씁니다)
local function oval(part: Part): Part
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

-- 앞(-Z)을 보는 리본. at: 매듭 자리, scale: 크기
local function bow(holder: Model, limb: BasePart, at: CFrame, scale: number, main: Color3, accent: Color3)
	for _, side in { 1, -1 } do
		local tilt = CFrame.Angles(0, 0, math.rad(side * 16))
		oval(Attach(holder, limb, "BowLoop", Vector3.new(0.9, 0.62, 0.34) * scale, at * CFrame.new(side * 0.46 * scale, 0.08 * scale, 0) * tilt, main, M.Fabric))
		Attach(holder, limb, "BowTail", Vector3.new(0.24, 0.7, 0.1) * scale, at * CFrame.new(side * 0.24 * scale, -0.44 * scale, 0.02) * tilt, main, M.Fabric)
	end
	Attach(holder, limb, "BowKnot", Vector3.one * 0.34 * scale, at * CFrame.new(0, 0, -0.06 * scale), accent, M.SmoothPlastic, BALL)
end

---------------------------------------------------------------- 모자
local PIRATE_HAT = { Shape = "Pirate", Main = rgb(38, 34, 46), Accent = rgb(225, 180, 80) }
local function equipHat(holder: Model, model: Model, item)
	local head = limbOf(model, "Head")
	if not head then
		return
	end
	local w = math.clamp(math.max(head.Size.X, head.Size.Z), 1, 1.6)
	local top = math.clamp(head.Size.Y, 1, 1.6) / 2
	local main, accent = item.Main, item.Accent
	local function add(name, size, offset, color, material, shape): Part
		return Attach(holder, head, name, size, offset, color, material, shape)
	end
	local glow: Part? = nil
	if item.Shape == "Crown" then
		for i = 0, 7 do
			local turn = CFrame.Angles(0, math.rad(i * 45), 0) * CFrame.new(0, 0, -w * 0.52)
			add("CrownBand", Vector3.new(w * 0.46, 0.35, 0.12), CFrame.new(0, top + 0.05, 0) * turn, main, M.Metal)
			local point = add("CrownPoint", Vector3.new(0.2, 0.5, 0.12), CFrame.new(0, top + 0.4, 0) * turn, main, M.Metal)
			add("CrownGem", Vector3.one * 0.2, CFrame.new(0, top + 0.7, 0) * turn, accent, M.Neon, BALL)
			glow = point
		end
	elseif item.Shape == "Wizard" then
		add("HatBrim", Vector3.new(0.14, w * 2.1, w * 2.1), CFrame.new(0, top - 0.05, 0) * UPRIGHT, main, M.Fabric, CYL)
		add("HatBand", Vector3.new(0.25, w * 1.24, w * 1.24), CFrame.new(0, top + 0.12, 0) * UPRIGHT, accent, M.Fabric, CYL)
		for i = 0, 4 do
			local size = w * (1.18 - i * 0.24)
			add("HatCone", Vector3.new(0.46, size, size), CFrame.new(0, top + 0.35 + i * 0.4, i * i * 0.04) * UPRIGHT, main, M.Fabric, CYL)
		end
		glow = add("HatStar", Vector3.one * 0.4, CFrame.new(0, top + 0.55, -w * 0.58), accent, M.Neon, BALL)
	elseif item.Shape == "Helmet" then
		add("Helmet", Vector3.new(w * 1.2, top * 1.3, w * 1.2), CFrame.new(0, top * 0.55, 0.03), main, M.Metal)
		add("HelmetBack", Vector3.new(w * 1.2, top * 1.2, w * 0.5), CFrame.new(0, -top * 0.4, w * 0.36), main, M.Metal)
		for _, side in { 1, -1 } do
			add("HelmetCheek", Vector3.new(0.14, top * 1.2, w * 0.8), CFrame.new(side * w * 0.58, -top * 0.4, -w * 0.15), main, M.Metal)
		end
		add("HelmetNose", Vector3.new(0.18, top * 1.1, 0.14), CFrame.new(0, 0, -w * 0.6), main, M.Metal)
		add("HelmetTrim", Vector3.new(w * 1.24, 0.14, w * 1.24), CFrame.new(0, top * 0.1 + 0.05, 0.03), rgb(220, 175, 80), M.Metal)
		for i = 0, 4 do
			add("Plume", Vector3.new(0.22, 0.75, 0.4), CFrame.new(0, top + 0.55 - i * i * 0.05, -0.5 + i * 0.32), accent, M.Fabric)
		end
	elseif item.Shape == "Halo" then
		for i = 0, 11 do
			glow = add("Halo", Vector3.new(w * 0.36, 0.14, 0.16), CFrame.new(0, top + 0.95, 0) * CFrame.Angles(0, math.rad(i * 30), 0) * CFrame.new(0, 0, -w * 0.62), main, M.Neon)
		end
	elseif item.Shape == "Ears" then
		for _, side in { 1, -1 } do
			local turn = CFrame.new(side * w * 0.36, top + 0.2, 0) * CFrame.Angles(0, 0, math.rad(side * -14))
			for i = 0, 2 do
				add("Ear", Vector3.new(w * (0.42 - i * 0.12), 0.32, 0.24), turn * CFrame.new(0, i * 0.28, 0), main, M.Fabric)
			end
			add("EarInside", Vector3.new(w * 0.2, 0.42, 0.1), turn * CFrame.new(0, 0.12, -0.1), accent, M.Fabric)
		end
	elseif item.Shape == "Straw" then
		add("HatBrim", Vector3.new(0.16, w * 2.5, w * 2.5), CFrame.new(0, top - 0.02, 0) * UPRIGHT, main, M.Fabric, CYL)
		add("HatTop", Vector3.new(0.6, w * 1.2, w * 1.2), CFrame.new(0, top + 0.3, 0) * UPRIGHT, main, M.Fabric, CYL)
		add("HatBand", Vector3.new(0.2, w * 1.25, w * 1.25), CFrame.new(0, top + 0.15, 0) * UPRIGHT, accent, M.Fabric, CYL)
	elseif item.Shape == "Horns" then
		for _, side in { 1, -1 } do
			add("Horn", Vector3.new(0.34, 0.6, 0.34), CFrame.new(side * w * 0.42, top + 0.12, -0.1) * CFrame.Angles(0, 0, math.rad(side * -35)), main, M.Slate)
			add("Horn", Vector3.new(0.26, 0.6, 0.26), CFrame.new(side * w * 0.62, top + 0.55, -0.1) * CFrame.Angles(0, 0, math.rad(side * -5)), main, M.Slate)
			add("HornTip", Vector3.new(0.17, 0.5, 0.17), CFrame.new(side * w * 0.55, top + 1, -0.1) * CFrame.Angles(0, 0, math.rad(side * 25)), accent, M.Neon)
		end
	elseif item.Shape == "Ribbon" then
		bow(holder, head, CFrame.new(w * 0.34, top + 0.16, -w * 0.12) * CFrame.Angles(0, math.rad(-12), math.rad(-14)), 1.15, main, accent)
	elseif item.Shape == "Flower" then
		for i = 0, 7 do
			local turn = CFrame.new(0, top * 0.72, 0) * CFrame.Angles(0, math.rad(i * 45), 0) * CFrame.new(0, 0, -w * 0.57)
			oval(add("Leaf", Vector3.new(w * 0.46, 0.2, 0.2), turn, rgb(110, 175, 95), M.Fabric))
			local color = if i % 3 == 0 then main elseif i % 3 == 1 then accent else rgb(255, 255, 255)
			local flower = turn * CFrame.new(0, 0.06, -0.08)
			for petal = 0, 3 do
				local a = math.rad(petal * 90 + 45)
				oval(add("Petal", Vector3.new(0.24, 0.24, 0.12), flower * CFrame.new(math.cos(a) * 0.13, math.sin(a) * 0.13, 0), color, M.SmoothPlastic))
			end
			glow = add("FlowerHeart", Vector3.one * 0.14, flower * CFrame.new(0, 0, -0.05), rgb(255, 220, 90), M.SmoothPlastic, BALL)
		end
	elseif item.Shape == "Bunny" then
		for _, side in { 1, -1 } do
			local turn = CFrame.new(side * w * 0.26, top + 0.62, 0) * CFrame.Angles(0, 0, math.rad(side * -10))
			oval(add("Ear", Vector3.new(0.46, 1.6, 0.3), turn, main, M.Fabric))
			oval(add("EarInside", Vector3.new(0.24, 1.15, 0.12), turn * CFrame.new(0, -0.05, -0.12), accent, M.Fabric))
		end
	elseif item.Shape == "Tiara" then
		for i = -3, 3 do
			local turn = CFrame.Angles(0, math.rad(i * 19), 0) * CFrame.new(0, 0, -w * 0.55)
			local height = 0.56 - math.abs(i) * 0.12
			add("TiaraBand", Vector3.new(w * 0.21, 0.12, 0.1), CFrame.new(0, top * 0.72, 0) * turn, main, M.Metal)
			add("TiaraPoint", Vector3.new(0.1, height, 0.08), CFrame.new(0, top * 0.72 + height / 2, 0) * turn, main, M.Metal)
			local gem = add("TiaraGem", Vector3.one * (if i == 0 then 0.28 else 0.16), CFrame.new(0, top * 0.72 + height, -0.02) * turn, accent, M.Neon, BALL)
			glow = if i == 0 then gem else glow
		end
	elseif item.Shape == "Bandana" then
		-- 이마에 두르고 옆에서 묶은 두건
		oval(add("BandanaTop", Vector3.new(w * 1.16, top * 1.35, w * 1.16), CFrame.new(0, top * 0.72, 0.02), main, M.Fabric))
		add("BandanaBand", Vector3.new(0.3, w * 1.19, w * 1.19), CFrame.new(0, top * 0.66, 0) * UPRIGHT, main:Lerp(Color3.new(), 0.18), M.Fabric, CYL)
		for i = -2, 2 do
			add("BandanaDot", Vector3.one * 0.14, CFrame.new(0, top * 0.68, 0) * CFrame.Angles(0, math.rad(i * 26), 0) * CFrame.new(0, 0, -w * 0.59), accent, M.SmoothPlastic, BALL)
		end
		for _, side in { 1, -1 } do
			add("BandanaTail", Vector3.new(0.22, 0.75, 0.1), CFrame.new(w * 0.52, top * 0.3, w * 0.34) * CFrame.Angles(math.rad(-18), 0, math.rad(20 + side * 16)), main, M.Fabric)
		end
	elseif item.Shape == "Pirate" then
		-- 앞뒤 챙을 세운 해적 모자와 해골
		oval(add("HatCrown", Vector3.new(w * 1.3, 1.1, w * 1.25), CFrame.new(0, top + 0.12, 0), main, M.Fabric))
		for _, side in { 1, -1 } do
			local flap = CFrame.new(0, top + 0.3, side * w * 0.62) * CFrame.Angles(math.rad(side * 14), 0, 0)
			add("HatFlap", Vector3.new(w * 1.5, 0.74, 0.14), flap, main, M.Fabric)
			add("HatTrim", Vector3.new(w * 1.54, 0.1, 0.18), flap * CFrame.new(0, 0.39, 0), accent, M.Metal)
			for _, out in { 1, -1 } do
				local wing = flap * CFrame.new(out * w * 0.86, -0.06, side * -0.1) * CFrame.Angles(0, math.rad(out * side * 24), math.rad(out * -16))
				add("HatFlap", Vector3.new(w * 0.52, 0.56, 0.14), wing, main, M.Fabric)
				add("HatTrim", Vector3.new(w * 0.52, 0.1, 0.18), wing * CFrame.new(0, 0.3, 0), accent, M.Metal)
			end
		end
		local face = CFrame.new(0, top + 0.32, -w * 0.62 - 0.1) * CFrame.Angles(math.rad(-14), 0, 0)
		local white = rgb(240, 238, 230)
		oval(add("HatSkull", Vector3.new(0.42, 0.38, 0.16), face, white, M.SmoothPlastic))
		add("HatJaw", Vector3.new(0.22, 0.16, 0.12), face * CFrame.new(0, -0.2, 0), white, M.SmoothPlastic)
		for _, side in { 1, -1 } do
			add("HatEye", Vector3.one * 0.11, face * CFrame.new(side * 0.09, 0, -0.06), rgb(20, 18, 24), M.SmoothPlastic, BALL)
		end
	end
	if glow then
		emit(glow, item.Style, 0.6)
	end
end

---------------------------------------------------------------- 원피스와 드레스 (Long: 긴 치마, Wings: 요정 날개)
local function equipDress(holder: Model, model: Model, chest: BasePart, item)
	local size, main, accent = chest.Size, item.Main, item.Accent
	local white = rgb(255, 250, 250)
	local top = Attach(holder, chest, "DressTop", Vector3.new(size.X * 1.06, size.Y * 0.98, size.Z * 1.14), CFrame.identity, main, M.Fabric)
	Attach(holder, chest, "DressFront", Vector3.new(size.X * 0.42, size.Y * 0.84, 0.1), CFrame.new(0, 0, -size.Z * 0.58), white, M.Fabric)
	Attach(holder, chest, "DressCollar", Vector3.new(size.X * 0.74, 0.2, size.Z * 1.2), CFrame.new(0, size.Y * 0.48, 0), white, M.Fabric)
	bow(holder, chest, CFrame.new(0, size.Y * 0.32, -size.Z * 0.66), 0.62, accent, white)
	emit(top, item.Style, 0.7)

	-- 아래로 갈수록 넓어지는 치마. 허리에 붙어서 걸을 때 같이 움직입니다
	local hips = limbOf(model, "LowerTorso")
	local waist = hips or chest
	local y = if hips then hips.Size.Y * 0.6 else -size.Y * 0.42
	local layers = if item.Long then 5 else 3
	local tall = size.Y * 0.27
	local widest = 0
	for i = 0, layers - 1 do
		widest = size.X * (1.12 + i * (if item.Long then 0.17 else 0.26))
		Attach(holder, waist, "Skirt", Vector3.new(tall * 1.04, widest, widest), CFrame.new(0, y - (i + 0.5) * tall, 0) * UPRIGHT, if i % 2 == 0 then main else main:Lerp(white, 0.25), M.Fabric, CYL)
	end
	y -= layers * tall
	Attach(holder, waist, "SkirtHem", Vector3.new(0.14, widest + 0.16, widest + 0.16), CFrame.new(0, y, 0) * UPRIGHT, accent, M.Fabric, CYL)
	for i = 0, 15 do
		local a = math.rad(i * 22.5)
		Attach(holder, waist, "SkirtLace", Vector3.one * 0.34, CFrame.new(math.cos(a) * widest / 2, y - 0.04, math.sin(a) * widest / 2), white, M.Fabric, BALL)
	end
	bow(holder, chest, CFrame.new(0, -size.Y * 0.42, size.Z * 0.72) * CFrame.Angles(0, math.pi, 0), 1.25, accent, white)

	for _, side in { "Right", "Left" } do
		local arm = limbOf(model, side .. "UpperArm", side .. " Arm")
		if arm then
			Attach(holder, arm, "Sleeve", Vector3.new(arm.Size.X * 1.06, size.Y * 0.42, arm.Size.Z * 1.06), CFrame.new(0, arm.Size.Y * 0.52 - size.Y * 0.21, 0), main, M.Fabric)
			oval(Attach(holder, arm, "PuffSleeve", Vector3.new(arm.Size.X * 1.6, size.Y * 0.62, arm.Size.Z * 1.6), CFrame.new(0, arm.Size.Y * 0.5 - size.Y * 0.2, 0), main, M.Fabric))
			Attach(holder, arm, "SleeveLace", Vector3.new(0.14, arm.Size.X * 1.34, arm.Size.X * 1.34), CFrame.new(0, arm.Size.Y * 0.5 - size.Y * 0.48, 0) * UPRIGHT, white, M.Fabric, CYL)
		end
		local foot = limbOf(model, side .. "Foot")
		if foot then
			Attach(holder, foot, "Shoe", foot.Size * Vector3.new(1.14, 1.1, 1.14), CFrame.identity, accent, M.SmoothPlastic)
		end
	end

	if item.Wings then
		for _, side in { 1, -1 } do
			for i, wing in { { 1.5, 2.5, 1.0, 0.75, -38 }, { 1.1, 1.7, 0.8, -0.55, -125 } } do
				local part = oval(Attach(holder, chest, "FairyWing", Vector3.new(wing[1], wing[2], 0.1),
					CFrame.new(side * wing[3], wing[4], size.Z * 0.62 + 0.1) * CFrame.Angles(0, math.rad(side * -18), math.rad(side * wing[5])), if i == 1 then accent:Lerp(white, 0.35) else main:Lerp(white, 0.35), M.Neon))
				part.Transparency = 0.45
			end
		end
	end
end

---------------------------------------------------------------- 동물 후드티 (뒤에 모자와 꼬리가 달려 있습니다)
local function equipHoodie(holder: Model, model: Model, chest: BasePart, item)
	local size, main, accent = chest.Size, item.Main, item.Accent
	local body = Attach(holder, chest, "HoodieBody", Vector3.new(size.X * 1.1, size.Y * 1.02, size.Z * 1.24), CFrame.identity, main, M.Fabric)
	oval(Attach(holder, chest, "Hood", Vector3.new(size.X * 0.92, 0.95, 0.9), CFrame.new(0, size.Y * 0.46, size.Z * 0.62), main, M.Fabric))
	emit(body, item.Style, 0.6)
	-- 앞주머니와 발바닥 무늬
	Attach(holder, chest, "HoodiePocket", Vector3.new(size.X * 0.66, size.Y * 0.3, 0.1), CFrame.new(0, -size.Y * 0.28, -size.Z * 0.64), main:Lerp(Color3.new(), 0.1), M.Fabric)
	local paw = CFrame.new(0, size.Y * 0.14, -size.Z * 0.63)
	oval(Attach(holder, chest, "Paw", Vector3.new(0.52, 0.42, 0.14), paw, accent, M.Fabric))
	for i = -1, 1 do
		oval(Attach(holder, chest, "PawToe", Vector3.new(0.2, 0.24, 0.14), paw * CFrame.new(i * 0.24, 0.34 - math.abs(i) * 0.06, 0), accent, M.Fabric))
	end
	for _, side in { 1, -1 } do
		Attach(holder, chest, "HoodieString", Vector3.new(0.08, 0.5, 0.08), CFrame.new(side * 0.24, size.Y * 0.28, -size.Z * 0.65), accent, M.Fabric)
	end
	local hips = limbOf(model, "LowerTorso")
	if hips then
		Attach(holder, hips, "HoodieHem", Vector3.new(size.X * 1.14, hips.Size.Y * 0.9, size.Z * 1.28), CFrame.new(0, hips.Size.Y * 0.1, 0), accent, M.Fabric)
	end
	oval(Attach(holder, hips or chest, "Tail", Vector3.new(0.72, 0.72, 0.66), CFrame.new(0, if hips then 0 else -size.Y * 0.4, size.Z * 0.8), accent, M.Fabric))
	for _, side in { "Right", "Left" } do
		for _, name in { "UpperArm", "LowerArm" } do
			local arm = limbOf(model, side .. name)
			if arm then
				Attach(holder, arm, "HoodieSleeve", arm.Size * Vector3.new(1.16, 1.02, 1.16), CFrame.identity, main, M.Fabric)
				if name == "LowerArm" then
					Attach(holder, arm, "HoodieCuff", Vector3.new(arm.Size.X * 1.22, 0.2, arm.Size.Z * 1.22), CFrame.new(0, -arm.Size.Y * 0.42, 0), accent, M.Fabric)
				end
			end
		end
	end
end

---------------------------------------------------------------- 해적 옷 (Coat: 금단추 선장 코트, Sailor: 줄무늬 선원 옷)
local function equipPirate(holder: Model, model: Model, chest: BasePart, item)
	local size, main, accent = chest.Size, item.Main, item.Accent
	local coat = item.Shape == "Coat"
	local white = rgb(248, 244, 236)
	local body = Attach(holder, chest, "PirateBody", Vector3.new(size.X * 1.1, size.Y * 1.02, size.Z * 1.22), CFrame.identity, main, M.Fabric)
	emit(body, item.Style, 0.6)
	local hips = limbOf(model, "LowerTorso")
	if coat then
		-- 하얀 셔츠, 접힌 깃, 금단추
		Attach(holder, chest, "CoatShirt", Vector3.new(size.X * 0.34, size.Y * 0.94, 0.1), CFrame.new(0, 0, -size.Z * 0.63), white, M.Fabric)
		oval(Attach(holder, chest, "CoatScarf", Vector3.new(size.X * 0.34, size.Y * 0.44, 0.24), CFrame.new(0, size.Y * 0.3, -size.Z * 0.68), white, M.Fabric))
		for _, side in { 1, -1 } do
			Attach(holder, chest, "CoatLapel", Vector3.new(size.X * 0.15, size.Y * 0.98, 0.12), CFrame.new(side * size.X * 0.24, 0, -size.Z * 0.65) * CFrame.Angles(0, 0, math.rad(side * 5)), accent, M.Fabric)
			for i = 0, 2 do
				Attach(holder, chest, "CoatButton", Vector3.one * 0.17, CFrame.new(side * size.X * 0.4, size.Y * (0.26 - i * 0.27), -size.Z * 0.64), accent, M.Metal, BALL)
			end
		end
	else
		for i = 0, 3 do
			Attach(holder, chest, "SailorStripe", Vector3.new(size.X * 1.12, size.Y * 0.12, size.Z * 1.24), CFrame.new(0, size.Y * (0.34 - i * 0.24), 0), accent, M.Fabric)
		end
		Attach(holder, chest, "SailorCollar", Vector3.new(size.X * 0.98, 0.16, size.Z * 1.3), CFrame.new(0, size.Y * 0.5, 0), accent, M.Fabric)
		bow(holder, chest, CFrame.new(0, size.Y * 0.36, -size.Z * 0.7), 0.5, rgb(215, 55, 60), rgb(215, 55, 60))
	end
	local waist = hips or chest
	local belt = if hips then hips.Size.Y * 0.28 else -size.Y * 0.44
	Attach(holder, waist, "PirateBelt", Vector3.new(size.X * 1.14, 0.3, size.Z * 1.28), CFrame.new(0, belt, 0), if coat then LEATHER else rgb(215, 55, 60), M.Fabric)
	if coat then
		Attach(holder, waist, "BeltBuckle", Vector3.new(0.44, 0.4, 0.12), CFrame.new(0, belt, -size.Z * 0.66), accent, M.Metal)
		-- 뒤로 길게 늘어지는 코트 자락
		for _, side in { 1, -1 } do
			local tail = CFrame.new(side * size.X * 0.3, belt - 1.05, size.Z * 0.62) * CFrame.Angles(math.rad(-9), 0, math.rad(side * 5))
			Attach(holder, waist, "CoatTail", Vector3.new(size.X * 0.58, 2, 0.16), tail, main, M.Fabric)
			Attach(holder, waist, "CoatTrim", Vector3.new(size.X * 0.58, 0.14, 0.2), tail * CFrame.new(0, -1, 0), accent, M.Fabric)
		end
	end
	for _, side in { "Right", "Left" } do
		for _, name in { "UpperArm", "LowerArm" } do
			local arm = limbOf(model, side .. name)
			if arm then
				Attach(holder, arm, "PirateSleeve", arm.Size * Vector3.new(1.14, 1.02, 1.14), CFrame.identity, main, M.Fabric)
				if not coat then
					Attach(holder, arm, "SleeveStripe", arm.Size * Vector3.new(1.17, 0.18, 1.17), CFrame.identity, accent, M.Fabric)
				elseif name == "LowerArm" then
					Attach(holder, arm, "CoatCuff", Vector3.new(arm.Size.X * 1.3, 0.34, arm.Size.Z * 1.3), CFrame.new(0, -arm.Size.Y * 0.36, 0), accent, M.Fabric)
				else
					Attach(holder, arm, "Epaulette", Vector3.new(arm.Size.X * 1.4, 0.18, arm.Size.Z * 1.34), CFrame.new(0, arm.Size.Y * 0.5, 0), accent, M.Metal)
				end
			end
		end
	end
end

---------------------------------------------------------------- 갑옷과 로브
local function equipArmor(holder: Model, model: Model, item)
	local chest = limbOf(model, "UpperTorso", "Torso")
	if not chest then
		return
	elseif item.Shape == "Dress" then
		equipDress(holder, model, chest, item)
		return
	elseif item.Shape == "Hoodie" then
		equipHoodie(holder, model, chest, item)
		return
	elseif item.Shape == "Coat" or item.Shape == "Sailor" then
		equipPirate(holder, model, chest, item)
		return
	end
	local size, main, accent = chest.Size, item.Main, item.Accent
	local robe = item.Shape == "Robe"
	local cloth = if robe then M.Fabric else M.Metal
	local plate = Attach(holder, chest, "ChestPlate", Vector3.new(size.X * 1.08, size.Y * 0.98, size.Z * 1.22), CFrame.identity, main, cloth)
	Attach(holder, chest, "ChestTrim", Vector3.new(size.X * 0.28, size.Y * 0.8, size.Z * 1.3), CFrame.identity, accent, cloth)
	Attach(holder, chest, "ChestGem", Vector3.one * 0.42, CFrame.new(0, size.Y * 0.22, -size.Z * 0.66), accent, M.Neon, BALL)
	Attach(holder, chest, "Collar", Vector3.new(size.X * 0.7, 0.25, size.Z * 1.25), CFrame.new(0, size.Y * 0.5, 0), accent, cloth)
	emit(plate, item.Style, 0.7)

	for _, side in { "Right", "Left" } do
		local arm = limbOf(model, side .. "UpperArm", side .. " Arm")
		if arm then
			local out = if side == "Right" then 1 else -1
			local y = arm.Size.Y * 0.42
			Attach(holder, arm, "Pauldron", Vector3.new(arm.Size.X * 1.35, 0.55, arm.Size.Z * 1.35), CFrame.new(out * 0.08, y, 0) * CFrame.Angles(0, 0, math.rad(out * -12)), main, cloth)
			Attach(holder, arm, "PauldronTrim", Vector3.new(arm.Size.X * 1.42, 0.14, arm.Size.Z * 1.42), CFrame.new(out * 0.12, y - 0.27, 0) * CFrame.Angles(0, 0, math.rad(out * -12)), accent, cloth)
			if not robe then
				Attach(holder, arm, "PauldronSpike", Vector3.new(0.22, 0.5, 0.22), CFrame.new(out * arm.Size.X * 0.5, y + 0.4, 0) * CFrame.Angles(0, 0, math.rad(out * -30)), accent, M.Metal)
			end
		end
		local leg = limbOf(model, side .. "UpperLeg", side .. " Leg")
		if leg then
			Attach(holder, leg, if robe then "RobeSkirt" else "LegGuard",
				Vector3.new(leg.Size.X * 1.18, leg.Size.Y * (if robe then 1.15 else 0.7), leg.Size.Z * 1.2),
				CFrame.new(0, if robe then -leg.Size.Y * 0.1 else leg.Size.Y * 0.12, 0), main, cloth)
		end
	end
	local cape = Attach(holder, chest, "Cape", Vector3.new(size.X * 0.95, 3, 0.12), CFrame.new(0, size.Y * 0.45 - 1.5, size.Z * 0.75) * CFrame.Angles(math.rad(-8), 0, 0), if robe then main else accent, M.Fabric)
	cape.CastShadow = true
end

---------------------------------------------------------------- 오라
local function equipAura(holder: Model, model: Model, item)
	local root = limbOf(model, "HumanoidRootPart")
	if not root then
		return
	end
	local field = Attach(holder, root, "AuraField", Vector3.new(3.4, 5, 3.4), CFrame.new(0, -0.3, 0), Color3.new(1, 1, 1), M.SmoothPlastic)
	field.Transparency = 1
	emit(field, item.Style, 2.2)
	local style = STYLES[item.Style]
	local light = Instance.new("PointLight")
	light.Color = style.Colors[2]
	light.Range = 10
	light.Brightness = 1.6
	light.Parent = field
	for _, x in { -0.9, 0.9 } do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = Vector3.new(x, 1.4, 0.6), Vector3.new(x, -0.6, 0.6)
		a.Parent, b.Parent = field, field
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a, b
		trail.Color = gradient(style.Colors)
		trail.Transparency = NumberSequence.new(0.45, 1)
		trail.Lifetime = 0.55
		trail.LightEmission = if item.Style == "Dark" then 0.1 else 0.8
		trail.Parent = field
	end
end

---------------------------------------------------------------- 처치 효과 상점 미리보기 모형
function Cosmetics.finisherPreview(holder: Model, root: BasePart, item)
	if item.Shape == "Tomb" then
		Attach(holder, root, "FinisherTomb", Vector3.new(2.2, 2.8, 0.7), CFrame.new(0, -0.2, 0), item.Main, M.Slate)
		Attach(holder, root, "FinisherTop", Vector3.new(0.7, 2.2, 2.2), CFrame.new(0, 1.2, 0) * SIDE_CYL, item.Main, M.Slate, CYL)
		Attach(holder, root, "FinisherCross", Vector3.new(0.9, 0.25, 0.8), CFrame.new(0, 0.4, 0), item.Accent, M.Neon)
	elseif item.Shape == "Coin" then
		for i = 0, 6 do
			local a = math.rad(i * 51)
			local coin = Attach(holder, root, "FinisherCoin", Vector3.new(0.18, 0.85, 0.85), CFrame.new(math.cos(a) * 1.1, -0.8 + i * 0.35, math.sin(a) * 1.1) * CFrame.Angles(a, a, 0), item.Main, M.Neon, CYL)
			emit(coin, "Star", 0.5)
		end
	elseif item.Shape == "Meteor" then
		local beam = Attach(holder, root, "FinisherBeam", Vector3.new(4.8, 1.5, 1.5), CFrame.new(0, 0.2, 0) * UPRIGHT, item.Main, M.Neon, CYL)
		beam.Transparency = 0.2
		Attach(holder, root, "FinisherRing", Vector3.new(0.25, 3.2, 3.2), CFrame.new(0, -1.5, 0) * UPRIGHT, item.Accent, M.Neon, CYL)
		emit(beam, "Galaxy", 1.5)
	else
		local core = Attach(holder, root, "FinisherCore", Vector3.one * 1.3, CFrame.new(0, 0.4, 0), item.Main, M.Neon, BALL)
		for i = 0, 7 do
			local a = math.rad(i * 45)
			Attach(holder, root, "FinisherSpark", Vector3.new(0.24, 0.24, 1.4), CFrame.new(math.cos(a) * 1.2, 0.4 + math.sin(a) * 1.2, 0) * CFrame.Angles(0, 0, a), if i % 2 == 0 then item.Main else item.Accent, M.Neon)
		end
		emit(core, item.Style, 1.4)
	end
end

-- look: { Weapon, Shield, Hat, Armor, Aura, Finisher } 물건 Id (없으면 기본 모습)
function Cosmetics.apply(model: Model, class: string, look: { [string]: string? }?)
	local old = model:FindFirstChild("Weapon")
	if old then
		old:Destroy()
	end
	local wear = look or {}
	local holder = Instance.new("Model")
	holder.Name = "Weapon"
	equipWeapon(holder, model, class, wear)
	if class == "Pirate" and not wear.Hat then
		equipHat(holder, model, PIRATE_HAT) -- 모자를 안 골랐으면 해적 모자를 씁니다
	end
	for slot, equip in { Hat = equipHat, Armor = equipArmor, Aura = equipAura } do
		local item = wear[slot] and Items.ById[wear[slot]]
		if item and item.Slot == slot then
			equip(holder, model, item)
		end
	end
	holder.Parent = model
end

return Cosmetics
