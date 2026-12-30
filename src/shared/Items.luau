-- 상점 물건 목록. 모두 겉모습만 바뀌고 성능은 같습니다.
-- Pass: 로벅스로 파는 게임패스 번호. 크리에이터 대시보드에서 만든 뒤 0 대신 그 번호를 적으세요.
--       0이면 실제 게임에서는 "준비 중"으로 나오고, 스튜디오에서는 공짜로 시험할 수 있습니다.
-- Robux: 대시보드에서 정할 때 참고할 추천 가격 (실제 가격은 대시보드 값이 표시됩니다)
-- Draw: 뽑기로 나오는 물건의 등급 (Rare 희귀, Epic 영웅, Legendary 전설). 보석으로 바로 살 수도 있습니다
-- Form: 무기 모양 (Cosmetics.luau), Effect: 공격할 때의 동작과 이펙트 (ShotSkins.luau). 피해는 같습니다
-- Id는 저장에 쓰이니 나중에 바꾸지 마세요.
local rgb = Color3.fromRGB
local M = Enum.Material
local Items = {}

Items.Slots = { "Weapon", "Shield", "Hat", "Armor", "Aura" }
Items.SlotNames = { Weapon = "무기", Shield = "방패", Hat = "모자", Armor = "갑옷", Aura = "오라" }

-- 무기 Style: 추가 효과 (Cosmetics.luau의 STYLES)
Items.List = {
	-- 기본 지급
	{ Id = "Warrior_Basic", Slot = "Weapon", Class = "Warrior", Name = "강철 검", Gold = 0, Blade = rgb(200, 205, 215), Accent = rgb(220, 175, 80), Body = rgb(150, 45, 45) },
	{ Id = "Archer_Basic", Slot = "Weapon", Class = "Archer", Name = "사냥꾼의 활", Gold = 0, Blade = rgb(200, 205, 215), Accent = rgb(85, 55, 35), Body = rgb(120, 75, 40) },
	{ Id = "Rogue_Basic", Slot = "Weapon", Class = "Rogue", Name = "쌍단검", Gold = 0, Blade = rgb(200, 205, 215), Accent = rgb(220, 175, 80), Body = rgb(45, 35, 60) },
	{ Id = "Mage_Basic", Slot = "Weapon", Class = "Mage", Name = "견습 지팡이", Gold = 0, Blade = rgb(255, 140, 60), Accent = rgb(220, 175, 80), Body = rgb(95, 65, 45) },
	-- 골드로 사는 무기
	{ Id = "Warrior_Ice", Slot = "Weapon", Class = "Warrior", Name = "서리 검", Gold = 300, Blade = rgb(150, 220, 255), Accent = rgb(235, 245, 255), Body = rgb(60, 110, 170), Material = M.Ice },
	{ Id = "Archer_Leaf", Slot = "Weapon", Class = "Archer", Name = "숲의 활", Gold = 300, Blade = rgb(150, 210, 140), Accent = rgb(230, 215, 150), Body = rgb(70, 130, 65) },
	{ Id = "Rogue_Venom", Slot = "Weapon", Class = "Rogue", Name = "맹독 단검", Gold = 300, Blade = rgb(130, 220, 90), Accent = rgb(50, 70, 45), Body = rgb(35, 50, 35) },
	{ Id = "Mage_Sea", Slot = "Weapon", Class = "Mage", Name = "바다 지팡이", Gold = 300, Blade = rgb(70, 200, 230), Accent = rgb(235, 245, 255), Body = rgb(50, 95, 130) },
	-- 로벅스 무기: 오로라, 용암, 번개
	{ Id = "Warrior_Aurora", Slot = "Weapon", Class = "Warrior", Name = "오로라 검", Pass = 0, Robux = 599, Style = "Aurora", Blade = rgb(120, 255, 210), Accent = rgb(235, 245, 255), Body = rgb(40, 50, 90), Material = M.Neon },
	{ Id = "Archer_Aurora", Slot = "Weapon", Class = "Archer", Name = "오로라 활", Pass = 0, Robux = 599, Style = "Aurora", Blade = rgb(120, 255, 210), Accent = rgb(235, 245, 255), Body = rgb(120, 255, 210), Material = M.Neon },
	{ Id = "Rogue_Aurora", Slot = "Weapon", Class = "Rogue", Name = "오로라 단검", Pass = 0, Robux = 599, Style = "Aurora", Blade = rgb(120, 255, 210), Accent = rgb(235, 245, 255), Body = rgb(40, 50, 90), Material = M.Neon },
	{ Id = "Mage_Aurora", Slot = "Weapon", Class = "Mage", Name = "오로라 지팡이", Pass = 0, Robux = 599, Style = "Aurora", Blade = rgb(120, 255, 210), Accent = rgb(235, 245, 255), Body = rgb(40, 50, 90) },
	{ Id = "Warrior_Lava", Slot = "Weapon", Class = "Warrior", Name = "용암 대검", Pass = 0, Robux = 399, Style = "Fire", Blade = rgb(255, 100, 30), Accent = rgb(60, 45, 45), Body = rgb(45, 35, 35), Material = M.Neon },
	{ Id = "Archer_Thunder", Slot = "Weapon", Class = "Archer", Name = "번개 활", Pass = 0, Robux = 399, Style = "Thunder", Blade = rgb(255, 240, 120), Accent = rgb(60, 60, 110), Body = rgb(255, 235, 100), Material = M.Neon },
	{ Id = "Rogue_Shadow", Slot = "Weapon", Class = "Rogue", Name = "그림자 단검", Pass = 0, Robux = 399, Style = "Dark", Blade = rgb(150, 60, 255), Accent = rgb(35, 25, 50), Body = rgb(25, 20, 35), Material = M.Neon },
	{ Id = "Mage_Star", Slot = "Weapon", Class = "Mage", Name = "별빛 지팡이", Pass = 0, Robux = 399, Style = "Star", Blade = rgb(255, 235, 140), Accent = rgb(150, 130, 255), Body = rgb(45, 40, 90) },
	-- 방패 (전사만 듭니다)
	{ Id = "Shield_Dragon", Slot = "Shield", Name = "용의 방패", Pass = 0, Robux = 249, Style = "Fire", Body = rgb(120, 25, 25), Accent = rgb(255, 170, 60) },
	{ Id = "Shield_Crystal", Slot = "Shield", Name = "수정 방패", Pass = 0, Robux = 249, Style = "Star", Body = rgb(130, 200, 255), Accent = rgb(235, 245, 255), Material = M.Glass },
	{ Id = "Shield_Aurora", Slot = "Shield", Name = "오로라 방패", Pass = 0, Robux = 449, Style = "Aurora", Body = rgb(120, 255, 210), Accent = rgb(40, 50, 90), Material = M.Neon },
	-- 모자
	{ Id = "Hat_Knight", Slot = "Hat", Name = "기사 투구", Pass = 0, Robux = 149, Shape = "Helmet", Main = rgb(175, 180, 195), Accent = rgb(190, 40, 40) },
	{ Id = "Hat_Wizard", Slot = "Hat", Name = "대마법사 모자", Pass = 0, Robux = 149, Shape = "Wizard", Main = rgb(65, 50, 135), Accent = rgb(255, 215, 90) },
	{ Id = "Hat_Crown", Slot = "Hat", Name = "왕의 왕관", Pass = 0, Robux = 299, Shape = "Crown", Main = rgb(255, 205, 80), Accent = rgb(230, 50, 80), Style = "Star" },
	{ Id = "Hat_Horns", Slot = "Hat", Name = "악마의 뿔", Pass = 0, Robux = 249, Shape = "Horns", Main = rgb(60, 20, 30), Accent = rgb(255, 70, 40) },
	-- 갑옷
	{ Id = "Armor_Knight", Slot = "Armor", Name = "왕실 기사 갑옷", Pass = 0, Robux = 349, Shape = "Plate", Main = rgb(180, 185, 200), Accent = rgb(220, 175, 80) },
	{ Id = "Armor_Dragon", Slot = "Armor", Name = "용비늘 갑옷", Pass = 0, Robux = 499, Shape = "Plate", Main = rgb(95, 25, 30), Accent = rgb(255, 140, 50), Style = "Fire" },
	{ Id = "Armor_Robe", Slot = "Armor", Name = "별빛 로브", Pass = 0, Robux = 399, Shape = "Robe", Main = rgb(45, 40, 100), Accent = rgb(255, 225, 130), Style = "Star" },
	-- 오라 (몸 전체 효과)
	{ Id = "Aura_Aurora", Slot = "Aura", Name = "오로라", Pass = 0, Robux = 699, Style = "Aurora" },
	{ Id = "Aura_Fire", Slot = "Aura", Name = "불꽃", Pass = 0, Robux = 449, Style = "Fire" },
	{ Id = "Aura_Thunder", Slot = "Aura", Name = "번개", Pass = 0, Robux = 449, Style = "Thunder" },
	{ Id = "Aura_Dark", Slot = "Aura", Name = "어둠", Pass = 0, Robux = 449, Style = "Dark" },
	-- 뽑기: 전설
	{ Id = "Warrior_Galaxy", Slot = "Weapon", Class = "Warrior", Name = "은하 검", Draw = "Legendary", Form = "Great", Blade = rgb(150, 110, 255), Accent = rgb(120, 230, 255), Body = rgb(30, 25, 70), Effect = "Galaxy", Style = "Galaxy", Material = M.Neon },
	{ Id = "Archer_Galaxy", Slot = "Weapon", Class = "Archer", Name = "은하 활", Draw = "Legendary", Form = "Wing", Blade = rgb(150, 110, 255), Accent = rgb(120, 230, 255), Body = rgb(150, 110, 255), Effect = "Galaxy", Style = "Galaxy", Material = M.Neon },
	{ Id = "Rogue_Galaxy", Slot = "Weapon", Class = "Rogue", Name = "은하 단검", Draw = "Legendary", Form = "Sickle", Blade = rgb(150, 110, 255), Accent = rgb(120, 230, 255), Body = rgb(30, 25, 70), Effect = "Galaxy", Style = "Galaxy", Material = M.Neon },
	{ Id = "Mage_Galaxy", Slot = "Weapon", Class = "Mage", Name = "은하 지팡이", Draw = "Legendary", Form = "Ring", Blade = rgb(150, 110, 255), Accent = rgb(120, 230, 255), Body = rgb(30, 25, 70), Effect = "Galaxy", Style = "Galaxy", Material = M.Neon },
	{ Id = "Warrior_Inferno", Slot = "Weapon", Class = "Warrior", Name = "염룡 대검", Draw = "Legendary", Form = "Great", Effect = "Inferno", Blade = rgb(255, 110, 35), Accent = rgb(255, 215, 90), Body = rgb(70, 20, 15), Style = "Fire", Material = M.Neon },
	{ Id = "Archer_Phoenix", Slot = "Weapon", Class = "Archer", Name = "불사조 활", Draw = "Legendary", Form = "Wing", Effect = "Phoenix", Blade = rgb(255, 90, 45), Accent = rgb(255, 205, 80), Body = rgb(200, 45, 25), Style = "Fire", Material = M.Neon },
	{ Id = "Rogue_Raven", Slot = "Weapon", Class = "Rogue", Name = "까마귀 단검", Draw = "Legendary", Form = "Sickle", Effect = "Raven", Blade = rgb(70, 45, 105), Accent = rgb(175, 90, 255), Body = rgb(25, 18, 35), Style = "Dark" },
	{ Id = "Rogue_Storm", Slot = "Weapon", Class = "Rogue", Name = "뇌전 단검", Draw = "Legendary", Effect = "Storm", Blade = rgb(140, 205, 255), Accent = rgb(255, 245, 150), Body = rgb(35, 45, 80), Style = "Thunder", Material = M.Neon },
	{ Id = "Mage_Inferno", Slot = "Weapon", Class = "Mage", Name = "화염룡 지팡이", Draw = "Legendary", Form = "Dragon", Effect = "Inferno", Blade = rgb(255, 120, 35), Accent = rgb(150, 35, 25), Body = rgb(60, 22, 18), Style = "Fire" },
	{ Id = "Mage_Storm", Slot = "Weapon", Class = "Mage", Name = "천둥 지팡이", Draw = "Legendary", Form = "Bolt", Effect = "Storm", Blade = rgb(140, 205, 255), Accent = rgb(255, 245, 130), Body = rgb(40, 50, 95), Style = "Thunder" },
	{ Id = "Armor_Celestial", Slot = "Armor", Name = "천공의 갑옷", Draw = "Legendary", Shape = "Plate", Main = rgb(235, 238, 250), Accent = rgb(110, 200, 255), Style = "Galaxy" },
	{ Id = "Aura_Galaxy", Slot = "Aura", Name = "은하수", Draw = "Legendary", Style = "Galaxy" },
	-- 뽑기: 영웅
	{ Id = "Warrior_Blossom", Slot = "Weapon", Class = "Warrior", Name = "벚꽃 검", Draw = "Epic", Form = "Katana", Blade = rgb(255, 170, 205), Accent = rgb(255, 235, 240), Body = rgb(120, 60, 70), Style = "Blossom" },
	{ Id = "Archer_Blossom", Slot = "Weapon", Class = "Archer", Name = "벚꽃 활", Draw = "Epic", Form = "Wing", Blade = rgb(255, 170, 205), Accent = rgb(255, 235, 240), Body = rgb(255, 170, 205), Style = "Blossom" },
	{ Id = "Rogue_Blossom", Slot = "Weapon", Class = "Rogue", Name = "벚꽃 단검", Draw = "Epic", Form = "Sickle", Blade = rgb(255, 170, 205), Accent = rgb(255, 235, 240), Body = rgb(120, 60, 70), Style = "Blossom" },
	{ Id = "Mage_Blossom", Slot = "Weapon", Class = "Mage", Name = "벚꽃 지팡이", Draw = "Epic", Form = "Petal", Blade = rgb(255, 170, 205), Accent = rgb(255, 235, 240), Body = rgb(120, 60, 70), Style = "Blossom" },
	{ Id = "Shield_Wave", Slot = "Shield", Name = "파도 방패", Draw = "Epic", Style = "Ocean", Body = rgb(40, 130, 200), Accent = rgb(200, 245, 255), Material = M.Glass },
	{ Id = "Hat_Halo", Slot = "Hat", Name = "천사의 고리", Draw = "Epic", Shape = "Halo", Main = rgb(255, 235, 150), Accent = rgb(255, 255, 255), Style = "Star" },
	{ Id = "Hat_Fox", Slot = "Hat", Name = "여우 귀", Draw = "Epic", Shape = "Ears", Main = rgb(235, 125, 50), Accent = rgb(255, 240, 225) },
	{ Id = "Armor_Blossom", Slot = "Armor", Name = "벚꽃 무사 갑옷", Draw = "Epic", Shape = "Plate", Main = rgb(150, 45, 80), Accent = rgb(255, 190, 215), Style = "Blossom" },
	{ Id = "Aura_Blossom", Slot = "Aura", Name = "벚꽃잎", Draw = "Epic", Style = "Blossom" },
	{ Id = "Aura_Ocean", Slot = "Aura", Name = "물방울", Draw = "Epic", Style = "Ocean" },
	-- 뽑기: 희귀
	{ Id = "Warrior_Candy", Slot = "Weapon", Class = "Warrior", Name = "사탕 검", Draw = "Rare", Form = "Stripe", Blade = rgb(255, 245, 250), Accent = rgb(255, 80, 110), Body = rgb(255, 130, 160), Material = M.SmoothPlastic },
	{ Id = "Archer_Candy", Slot = "Weapon", Class = "Archer", Name = "사탕 활", Draw = "Rare", Form = "Stripe", Blade = rgb(255, 245, 250), Accent = rgb(255, 80, 110), Body = rgb(255, 245, 250), Material = M.SmoothPlastic },
	{ Id = "Rogue_Candy", Slot = "Weapon", Class = "Rogue", Name = "사탕 단검", Draw = "Rare", Form = "Stripe", Blade = rgb(255, 245, 250), Accent = rgb(255, 80, 110), Body = rgb(255, 130, 160), Material = M.SmoothPlastic },
	{ Id = "Mage_Candy", Slot = "Weapon", Class = "Mage", Name = "사탕 지팡이", Draw = "Rare", Form = "Stripe", Blade = rgb(255, 245, 250), Accent = rgb(255, 80, 110), Body = rgb(255, 130, 160), Material = M.SmoothPlastic },
	{ Id = "Warrior_Gold", Slot = "Weapon", Class = "Warrior", Name = "황금 검", Draw = "Rare", Blade = rgb(255, 215, 95), Accent = rgb(255, 245, 200), Body = rgb(130, 85, 30) },
	{ Id = "Archer_Gold", Slot = "Weapon", Class = "Archer", Name = "황금 활", Draw = "Rare", Blade = rgb(255, 215, 95), Accent = rgb(255, 245, 200), Body = rgb(130, 85, 30) },
	{ Id = "Rogue_Gold", Slot = "Weapon", Class = "Rogue", Name = "황금 단검", Draw = "Rare", Blade = rgb(255, 215, 95), Accent = rgb(255, 245, 200), Body = rgb(130, 85, 30) },
	{ Id = "Mage_Gold", Slot = "Weapon", Class = "Mage", Name = "황금 지팡이", Draw = "Rare", Blade = rgb(255, 215, 95), Accent = rgb(255, 245, 200), Body = rgb(130, 85, 30) },
	{ Id = "Warrior_Jungle", Slot = "Weapon", Class = "Warrior", Name = "정글 검", Draw = "Rare", Form = "Stripe", Blade = rgb(140, 175, 90), Accent = rgb(235, 200, 110), Body = rgb(75, 95, 50) },
	{ Id = "Archer_Jungle", Slot = "Weapon", Class = "Archer", Name = "정글 활", Draw = "Rare", Form = "Stripe", Blade = rgb(140, 175, 90), Accent = rgb(235, 200, 110), Body = rgb(140, 175, 90) },
	{ Id = "Rogue_Jungle", Slot = "Weapon", Class = "Rogue", Name = "정글 단검", Draw = "Rare", Form = "Stripe", Blade = rgb(140, 175, 90), Accent = rgb(235, 200, 110), Body = rgb(75, 95, 50) },
	{ Id = "Mage_Jungle", Slot = "Weapon", Class = "Mage", Name = "정글 지팡이", Draw = "Rare", Form = "Stripe", Blade = rgb(140, 175, 90), Accent = rgb(235, 200, 110), Body = rgb(75, 95, 50) },
	{ Id = "Hat_Straw", Slot = "Hat", Name = "밀짚모자", Draw = "Rare", Shape = "Straw", Main = rgb(230, 200, 120), Accent = rgb(200, 60, 50) },
	{ Id = "Hat_Cat", Slot = "Hat", Name = "검은 고양이 귀", Draw = "Rare", Shape = "Ears", Main = rgb(40, 38, 48), Accent = rgb(255, 160, 185) },
	{ Id = "Shield_Candy", Slot = "Shield", Name = "사탕 방패", Draw = "Rare", Body = rgb(255, 130, 160), Accent = rgb(255, 245, 250), Material = M.SmoothPlastic },
	{ Id = "Armor_Ranger", Slot = "Armor", Name = "숲지기 로브", Draw = "Rare", Shape = "Robe", Main = rgb(60, 100, 60), Accent = rgb(215, 185, 110) },
}

-- Chance: 이 등급이 나올 확률(%, 세 등급 합계 100). 같은 등급의 스킨 수로 나눠 갖습니다 (전설은 하나에 0.1%)
-- Gems: 바로 살 때 보석 가격, Back: 이미 가진 것이 나오면 돌려주는 골드
Items.RarityOrder = { "Legendary", "Epic", "Rare" }
Items.Rarities = {
	Legendary = { Name = "전설", Chance = 1.2, Gems = 4000, Back = 1000, Color = rgb(255, 190, 70) },
	Epic = { Name = "영웅", Chance = 14.8, Gems = 700, Back = 150, Color = rgb(195, 125, 255) },
	Rare = { Name = "희귀", Chance = 84, Gems = 200, Back = 60, Color = rgb(105, 185, 255) },
}

-- 보석 묶음. Product: 크리에이터 대시보드에서 만든 개발자 상품 번호 (0이면 스튜디오에서만 공짜로 시험)
Items.Packs = {
	{ Id = "Gems_Small", Product = 0, Gems = 80, Robux = 99 },
	{ Id = "Gems_Medium", Product = 0, Gems = 260, Robux = 299 },
	{ Id = "Gems_Large", Product = 0, Gems = 950, Robux = 999 },
}

Items.ById = {}
for _, item in Items.List do
	Items.ById[item.Id] = item
end

-- 뽑기 상자에 든 것. 같은 등급끼리는 확률이 똑같습니다
Items.Pool = {}
do
	local count = {}
	for _, item in Items.List do
		if item.Draw then
			table.insert(Items.Pool, item)
			count[item.Draw] = (count[item.Draw] or 0) + 1
		end
	end
	for _, item in Items.Pool do
		item.Gems = Items.Rarities[item.Draw].Gems
		item.Chance = Items.Rarities[item.Draw].Chance / count[item.Draw]
	end
end

function Items.roll(rng: Random)
	local at = rng:NextNumber() * 100
	for _, item in Items.Pool do
		at -= item.Chance
		if at < 0 then
			return item
		end
	end
	return Items.Pool[#Items.Pool]
end

-- 장착 칸 이름. 무기는 직업마다 따로 기억합니다
function Items.key(item): string
	return if item.Slot == "Weapon" then "Weapon_" .. item.Class else item.Slot
end

function Items.weapon(class: string, id: string?)
	local item = id and Items.ById[id]
	return if item and item.Slot == "Weapon" and item.Class == class then item else Items.ById[class .. "_Basic"]
end

-- 전체 장착 상태(equipped)에서 이 직업에 보일 것만 고릅니다
function Items.look(equipped: { [string]: string }, class: string)
	return {
		Weapon = equipped["Weapon_" .. class],
		Shield = equipped.Shield,
		Hat = equipped.Hat,
		Armor = equipped.Armor,
		Aura = equipped.Aura,
	}
end

return Items
