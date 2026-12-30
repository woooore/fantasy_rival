-- 무기, 방패, 모자, 갑옷, 오라를 캐릭터에 입힙니다. 서버와 상점 입어보기가 같이 씁니다
local CollectionService = game:GetService("CollectionService")
local Attach = require(script.Parent.Attach)
local Items = require(script.Parent.Items)
local Cosmetics = {}

local rgb = Color3.fromRGB
local M = Enum.Material
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local LEATHER = rgb(85, 55, 35)
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- 원기둥을 세우는 회전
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

-- 색이 계속 흐르는 오로라 파트. 실제 색 변화는 각자 화면(Effects)에서 처리합니다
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
-- offset: 손바닥 기준. 팔을 내렸을 때 -Y가 아래, -Z가 앞
local function equipWeapon(holder: Model, model: Model, class: string, look)
	local right, left = limbOf(model, "RightHand", "Right Arm"), limbOf(model, "LeftHand", "Left Arm")
	if not right or not left then
		return
	end
	-- R6는 팔 전체가 한 파트라 손 위치만큼 아래로 내립니다
	local palm = if right.Name == "Right Arm" then CFrame.new(0, -0.85, 0) else CFrame.identity
	local function add(limb, name, size, offset, color, material, shape): Part
		return Attach(holder, limb, name, size, palm * offset, color, material, shape)
	end
	local item = Items.weapon(class, look.Weapon)
	local blade, accent, body, style = item.Blade, item.Accent, item.Body, item.Style
	local shine = item.Material or M.Metal
	local fancy = style ~= nil
	local form = item.Form
	-- 사탕, 정글 무기의 줄무늬
	local function stripes(limb, width: number, from: number, to: number, count: number)
		if form == "Stripe" then
			for i = 0, count - 1 do
				add(limb, "Stripe", Vector3.new(0.2, width, 0.22), CFrame.new(0, 0, from + (to - from) * i / (count - 1)) * CFrame.Angles(math.rad(25), 0, 0), accent, M.SmoothPlastic)
			end
		end
	end

	if class == "Warrior" then
		local long = if form == "Katana" then 6.2 elseif fancy then 5.8 else 5.4
		local width = if form == "Katana" then 0.36 elseif form == "Great" then 0.95 elseif fancy then 0.75 else 0.62
		add(right, "Handle", Vector3.new(0.25, 0.25, 1.1), CFrame.new(0, 0, 0), LEATHER, M.Fabric)
		add(right, "Guard", if form == "Katana" then Vector3.new(0.8, 0.8, 0.16) else Vector3.new(0.3, 1.3, 0.25), CFrame.new(0, 0, -0.6), accent, M.Metal)
		local main = add(right, "Blade", Vector3.new(0.14, width, long), CFrame.new(0, 0, -0.7 - long / 2), blade, shine)
		local tip = add(right, "Tip", Vector3.new(0.14, width * 0.7, 0.5), CFrame.new(0, 0, -0.9 - long), blade, shine)
		stripes(right, 0.67, -1.2, -0.4 - long, 5)
		if form == "Great" then
			-- 칼날 둘레에 떠 있는 별 조각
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

		local shield = look.Shield and Items.ById[look.Shield]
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
	elseif class == "Archer" then
		local wood = item.Material or M.Wood
		add(left, "BowGrip", Vector3.new(0.28, 0.35, 1.1), CFrame.new(0, 0, 0), accent, M.Fabric)
		for _, side in { 1, -1 } do
			local limb = add(left, "Limb", Vector3.new(0.2, 0.25, 1.4), CFrame.new(0, 0.15, side * 1.15) * CFrame.Angles(math.rad(side * -15), 0, 0), body, wood)
			local tip = add(left, "LimbTip", Vector3.new(0.16, 0.2, 1), CFrame.new(0, 0.6, side * 2.15) * CFrame.Angles(math.rad(side * -35), 0, 0), body, wood)
			if form == "Wing" then
				-- 깃털 날개
				for i = 0, 3 do
					add(left, "Feather", Vector3.new(0.1, 1.2 - i * 0.2, 0.3), CFrame.new(0, -0.35 + i * 0.2, side * (0.95 + i * 0.42)) * CFrame.Angles(math.rad(side * (30 + i * 8)), 0, 0), accent, if style == "Galaxy" then M.Neon else M.Fabric)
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
	elseif class == "Rogue" then
		for _, limb in { right, left } do
			add(limb, "Handle", Vector3.new(0.25, 0.25, 0.8), CFrame.new(0, 0, 0), body, M.Fabric)
			add(limb, "Guard", Vector3.new(0.25, 0.8, 0.2), CFrame.new(0, 0, -0.45), accent, M.Metal)
			local main = add(limb, "Blade", Vector3.new(0.12, 0.4, if fancy then 2.4 else 1.9), CFrame.new(0, 0, if fancy then -1.7 else -1.45), blade, shine)
			stripes(limb, 0.45, -0.8, -2, 3)
			if form == "Sickle" then
				-- 낫처럼 휘어진 날
				for i = 0, 2 do
					add(limb, "Hook", Vector3.new(0.12, 0.34 - i * 0.07, 0.8), CFrame.new(0, 0.18 + i * 0.42, -2.95 - i * 0.12) * CFrame.Angles(math.rad(40 + i * 28), 0, 0), blade, shine)
				end
			elseif fancy then
				add(limb, "Barb", Vector3.new(0.12, 0.7, 0.3), CFrame.new(0, 0.3, -1) * CFrame.Angles(math.rad(40), 0, 0), blade, shine)
			end
			flow(main, style)
			emit(main, style, 0.8)
		end
	elseif class == "Mage" then
		add(right, "Staff", Vector3.new(0.28, 0.28, 5.4), CFrame.new(0, 0, -0.6), body, M.Wood)
		add(right, "StaffRing", Vector3.new(0.35, 1.1, 0.35), CFrame.new(0, 0, -3.1), accent, M.Metal)
		local orbSize = if fancy then 1.3 else 1
		local orb = add(right, "Orb", Vector3.one * orbSize, CFrame.new(0, 0, -3.9), blade, M.Neon, BALL)
		stripes(right, 0.34, -2.4, 1.6, 5)
		if form == "Ring" or form == "Petal" then
			-- 구슬을 둘러싼 별 고리나 꽃잎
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
			-- 구슬을 문 용의 턱과 뿔
			for _, side in { 1, -1 } do
				add(right, "Jaw", Vector3.new(0.3, 0.3, 1.5), CFrame.new(0, side * 0.75, -3.8) * CFrame.Angles(math.rad(side * -18), 0, 0), accent, M.Metal)
				add(right, "Fang", Vector3.new(0.16, 0.5, 0.2), CFrame.new(0, side * 0.62, -4.6), rgb(255, 240, 215), M.SmoothPlastic)
				add(right, "Horn", Vector3.new(0.2, 0.2, 1.4), CFrame.new(side * 0.6, 0.55, -2.7) * CFrame.Angles(math.rad(35), math.rad(side * -25), 0), accent, M.Metal)
			end
		elseif form == "Bolt" then
			-- 번개 모양 뿔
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
end

---------------------------------------------------------------- 모자
local function equipHat(holder: Model, model: Model, item)
	local head = limbOf(model, "Head")
	if not head then
		return
	end
	-- 머리 크기가 아바타마다 달라 비율로 맞춥니다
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
	end
	if glow then
		emit(glow, item.Style, 0.6)
	end
end

---------------------------------------------------------------- 갑옷
local function equipArmor(holder: Model, model: Model, item)
	local chest = limbOf(model, "UpperTorso", "Torso")
	if not chest then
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
	-- 등 뒤 망토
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
	-- 움직일 때 남는 빛줄기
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

-- look: { Weapon, Shield, Hat, Armor, Aura } 물건 Id (없으면 기본 모습)
function Cosmetics.apply(model: Model, class: string, look: { [string]: string? }?)
	local old = model:FindFirstChild("Weapon")
	if old then
		old:Destroy()
	end
	local wear = look or {}
	local holder = Instance.new("Model")
	holder.Name = "Weapon"
	equipWeapon(holder, model, class, wear)
	for slot, equip in { Hat = equipHat, Armor = equipArmor, Aura = equipAura } do
		local item = wear[slot] and Items.ById[wear[slot]]
		if item and item.Slot == slot then
			equip(holder, model, item)
		end
	end
	holder.Parent = model
end

return Cosmetics
