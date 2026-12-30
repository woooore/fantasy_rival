-- 상점 물건 목록. 모두 겉모습만 바뀌고 성능은 같습니다.
-- Pass: 로벅스로 파는 게임패스 번호. 크리에이터 대시보드에서 만든 뒤 0 대신 그 번호를 적으세요.
--       0이면 실제 게임에서는 "준비 중"으로 나오고, 스튜디오에서는 공짜로 시험할 수 있습니다.
-- Robux: 대시보드에서 정할 때 참고할 추천 가격 (실제 가격은 대시보드 값이 표시됩니다)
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
	{ Id = "Warrior_Aurora", Slot = "Weapon", Class = "Warrior", Name = "오로라 검", Pass = 0, Robux = 299, Style = "Aurora", Blade = rgb(120, 255, 210), Accent = rgb(235, 245, 255), Body = rgb(40, 50, 90), Material = M.Neon },
	{ Id = "Archer_Aurora", Slot = "Weapon", Class = "Archer", Name = "오로라 활", Pass = 0, Robux = 299, Style = "Aurora", Blade = rgb(120, 255, 210), Accent = rgb(235, 245, 255), Body = rgb(120, 255, 210), Material = M.Neon },
	{ Id = "Rogue_Aurora", Slot = "Weapon", Class = "Rogue", Name = "오로라 단검", Pass = 0, Robux = 299, Style = "Aurora", Blade = rgb(120, 255, 210), Accent = rgb(235, 245, 255), Body = rgb(40, 50, 90), Material = M.Neon },
	{ Id = "Mage_Aurora", Slot = "Weapon", Class = "Mage", Name = "오로라 지팡이", Pass = 0, Robux = 299, Style = "Aurora", Blade = rgb(120, 255, 210), Accent = rgb(235, 245, 255), Body = rgb(40, 50, 90) },
	{ Id = "Warrior_Lava", Slot = "Weapon", Class = "Warrior", Name = "용암 대검", Pass = 0, Robux = 199, Style = "Fire", Blade = rgb(255, 100, 30), Accent = rgb(60, 45, 45), Body = rgb(45, 35, 35), Material = M.Neon },
	{ Id = "Archer_Thunder", Slot = "Weapon", Class = "Archer", Name = "번개 활", Pass = 0, Robux = 199, Style = "Thunder", Blade = rgb(255, 240, 120), Accent = rgb(60, 60, 110), Body = rgb(255, 235, 100), Material = M.Neon },
	{ Id = "Rogue_Shadow", Slot = "Weapon", Class = "Rogue", Name = "그림자 단검", Pass = 0, Robux = 199, Style = "Dark", Blade = rgb(150, 60, 255), Accent = rgb(35, 25, 50), Body = rgb(25, 20, 35), Material = M.Neon },
	{ Id = "Mage_Star", Slot = "Weapon", Class = "Mage", Name = "별빛 지팡이", Pass = 0, Robux = 199, Style = "Star", Blade = rgb(255, 235, 140), Accent = rgb(150, 130, 255), Body = rgb(45, 40, 90) },
	-- 방패 (전사만 듭니다)
	{ Id = "Shield_Dragon", Slot = "Shield", Name = "용의 방패", Pass = 0, Robux = 149, Style = "Fire", Body = rgb(120, 25, 25), Accent = rgb(255, 170, 60) },
	{ Id = "Shield_Crystal", Slot = "Shield", Name = "수정 방패", Pass = 0, Robux = 149, Style = "Star", Body = rgb(130, 200, 255), Accent = rgb(235, 245, 255), Material = M.Glass },
	{ Id = "Shield_Aurora", Slot = "Shield", Name = "오로라 방패", Pass = 0, Robux = 249, Style = "Aurora", Body = rgb(120, 255, 210), Accent = rgb(40, 50, 90), Material = M.Neon },
	-- 모자
	{ Id = "Hat_Knight", Slot = "Hat", Name = "기사 투구", Pass = 0, Robux = 99, Shape = "Helmet", Main = rgb(175, 180, 195), Accent = rgb(190, 40, 40) },
	{ Id = "Hat_Wizard", Slot = "Hat", Name = "대마법사 모자", Pass = 0, Robux = 99, Shape = "Wizard", Main = rgb(65, 50, 135), Accent = rgb(255, 215, 90) },
	{ Id = "Hat_Crown", Slot = "Hat", Name = "왕의 왕관", Pass = 0, Robux = 199, Shape = "Crown", Main = rgb(255, 205, 80), Accent = rgb(230, 50, 80), Style = "Star" },
	{ Id = "Hat_Horns", Slot = "Hat", Name = "악마의 뿔", Pass = 0, Robux = 149, Shape = "Horns", Main = rgb(60, 20, 30), Accent = rgb(255, 70, 40) },
	-- 갑옷
	{ Id = "Armor_Knight", Slot = "Armor", Name = "왕실 기사 갑옷", Pass = 0, Robux = 199, Shape = "Plate", Main = rgb(180, 185, 200), Accent = rgb(220, 175, 80) },
	{ Id = "Armor_Dragon", Slot = "Armor", Name = "용비늘 갑옷", Pass = 0, Robux = 299, Shape = "Plate", Main = rgb(95, 25, 30), Accent = rgb(255, 140, 50), Style = "Fire" },
	{ Id = "Armor_Robe", Slot = "Armor", Name = "별빛 로브", Pass = 0, Robux = 249, Shape = "Robe", Main = rgb(45, 40, 100), Accent = rgb(255, 225, 130), Style = "Star" },
	-- 오라 (몸 전체 효과)
	{ Id = "Aura_Aurora", Slot = "Aura", Name = "오로라", Pass = 0, Robux = 399, Style = "Aurora" },
	{ Id = "Aura_Fire", Slot = "Aura", Name = "불꽃", Pass = 0, Robux = 249, Style = "Fire" },
	{ Id = "Aura_Thunder", Slot = "Aura", Name = "번개", Pass = 0, Robux = 249, Style = "Thunder" },
	{ Id = "Aura_Dark", Slot = "Aura", Name = "어둠", Pass = 0, Robux = 249, Style = "Dark" },
}

Items.ById = {}
for _, item in Items.List do
	Items.ById[item.Id] = item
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
