-- 상점 물건 목록. 모두 겉모습과 연출만 바뀌고 공격력·사거리·판정 등 성능은 같습니다.
-- Pass: 로벅스로 파는 게임패스 번호. 크리에이터 대시보드에서 만든 뒤 0 대신 그 번호를 적으세요.
--       0이면 실제 게임에서는 "준비 중"으로 나오고, 스튜디오에서는 공짜로 시험할 수 있습니다.
-- Robux: 대시보드에서 정할 때 참고할 추천 가격 (실제 가격은 대시보드 값이 표시됩니다)
-- Draw: 뽑기로 나오는 물건의 등급 (Rare 희귀, Epic 영웅, Legendary 전설). 보석으로 바로 살 수도 있습니다
-- Shape: 모자와 옷 모양 (Dress에 Long = true면 긴 치마, Wings = true면 요정 날개)
-- Form: 무기 모양 (Cosmetics.luau), ShotForm: 날아가는 탄환 모양 (Effects.luau), Effect: 전설/특수 이펙트 (ShotSkins.luau)
-- Id는 저장에 쓰이니 나중에 바꾸지 마세요.
local rgb = Color3.fromRGB
local M = Enum.Material
local Items = {}

Items.Slots = { "Weapon", "Shield", "Hat", "Armor", "Aura", "Finisher" }
Items.SlotNames = { Weapon = "무기", Shield = "방패", Hat = "모자", Armor = "옷", Aura = "오라", Finisher = "처치 효과" }

-- 첫 결제 문턱을 낮추는 계정당 1회 특가 스타터 팩
Items.StarterPack = {
	Id = "Starter_Pack",
	Pass = 2136033922,
	Robux = 99,
	Name = "첫 결제 스타터 팩",
	Desc = "콘서트 응원 형광봉 + 정지 표지판 방패 + 보석 150개 + 1,000골드",
	Rewards = { "Warrior_Glowstick", "Shield_Stop" },
	Gems = 150,
	Gold = 1000,
}

-- 날마다 처음 들어오면 저절로 들려 주는 체험 무기 (직접 고르는 하루 1판 체험과는 따로 셉니다)
Items.DailyTrial = "Warrior_Tuna"

-- 직업별 오늘의 추천 1판 무료 체험 스킨
Items.TrialDefaults = {
	Warrior = "Warrior_Glowstick",
	Archer = "Archer_Guitar",
	Rogue = "Rogue_Stone",
	Mage = "Mage_Boba",
	Pirate = "Pirate_Banana",
}

Items.List = {
	-- 기본 지급
	{ Id = "Warrior_Basic", Slot = "Weapon", Class = "Warrior", Name = "강철 검", Gold = 0, Blade = rgb(200, 205, 215), Accent = rgb(220, 175, 80), Body = rgb(150, 45, 45) },
	{ Id = "Archer_Basic", Slot = "Weapon", Class = "Archer", Name = "사냥꾼의 활", Gold = 0, Blade = rgb(200, 205, 215), Accent = rgb(85, 55, 35), Body = rgb(120, 75, 40) },
	{ Id = "Rogue_Basic", Slot = "Weapon", Class = "Rogue", Name = "쌍단검", Gold = 0, Blade = rgb(200, 205, 215), Accent = rgb(220, 175, 80), Body = rgb(45, 35, 60) },
	{ Id = "Mage_Basic", Slot = "Weapon", Class = "Mage", Name = "견습 지팡이", Gold = 0, Blade = rgb(255, 140, 60), Accent = rgb(220, 175, 80), Body = rgb(95, 65, 45) },
	{ Id = "Pirate_Basic", Slot = "Weapon", Class = "Pirate", Name = "리볼버와 해적칼", Gold = 0, Blade = rgb(205, 210, 220), Accent = rgb(225, 180, 80), Body = rgb(105, 62, 38) },
	-- 골드로 사는 무기
	{ Id = "Warrior_Ice", Slot = "Weapon", Class = "Warrior", Name = "서리 검", Gold = 300, Blade = rgb(150, 220, 255), Accent = rgb(235, 245, 255), Body = rgb(60, 110, 170), Material = M.Ice },
	{ Id = "Archer_Leaf", Slot = "Weapon", Class = "Archer", Name = "숲의 활", Gold = 300, Blade = rgb(150, 210, 140), Accent = rgb(230, 215, 150), Body = rgb(70, 130, 65) },
	{ Id = "Rogue_Venom", Slot = "Weapon", Class = "Rogue", Name = "맹독 단검", Gold = 300, Blade = rgb(130, 220, 90), Accent = rgb(50, 70, 45), Body = rgb(35, 50, 35) },
	{ Id = "Pirate_Coral", Slot = "Weapon", Class = "Pirate", Name = "산호 해적칼", Gold = 300, Blade = rgb(255, 150, 130), Accent = rgb(255, 235, 215), Body = rgb(40, 120, 130) },
	{ Id = "Mage_Sea", Slot = "Weapon", Class = "Mage", Name = "바다 지팡이", Gold = 300, Blade = rgb(70, 200, 230), Accent = rgb(235, 245, 255), Body = rgb(50, 95, 130) },

	-- 이색/개그 유료 무기 스킨 (외형과 투사체 디자인이 통째로 바뀌며 성능은 동일)
	{ Id = "Warrior_Glowstick", Slot = "Weapon", Class = "Warrior", Name = "콘서트 응원 형광봉", Pass = 2136351055, Robux = 299, Form = "Glowstick", Effect = "Idol", Style = "Aurora", Blade = rgb(255, 95, 205), Accent = rgb(95, 245, 255), Body = rgb(35, 32, 48), Material = M.Neon },
	{ Id = "Warrior_Tuna", Slot = "Weapon", Class = "Warrior", Name = "거대 냉동 참치", Pass = 2135989983, Robux = 349, Form = "Fish", Style = "Ocean", Blade = rgb(125, 185, 230), Accent = rgb(230, 242, 255), Body = rgb(55, 95, 150), Material = M.SmoothPlastic },
	{ Id = "Archer_Slingshot", Slot = "Weapon", Class = "Archer", Name = "참나무 고무줄 새총", Pass = 2136520677, Robux = 299, Form = "Slingshot", ShotForm = "Stone", Blade = rgb(165, 165, 172), Accent = rgb(225, 175, 90), Body = rgb(135, 88, 48), Material = M.Wood },
	{ Id = "Archer_Guitar", Slot = "Weapon", Class = "Archer", Name = "네온 일렉기타 활", Pass = 2136406686, Robux = 449, Form = "Guitar", ShotForm = "Note", Effect = "Idol", Style = "Aurora", Blade = rgb(255, 80, 190), Accent = rgb(95, 245, 255), Body = rgb(40, 30, 70), Material = M.Neon },
	{ Id = "Rogue_Stone", Slot = "Weapon", Class = "Rogue", Name = "야생 짱돌과 부싯돌", Pass = 2136600331, Robux = 299, Form = "Stone", ShotForm = "Stone", Blade = rgb(148, 146, 142), Accent = rgb(110, 82, 52), Body = rgb(95, 70, 45), Material = M.Slate },
	{ Id = "Rogue_Pizza", Slot = "Weapon", Class = "Rogue", Name = "피자 배달부 세트", Pass = 2136486727, Robux = 349, Form = "Chef", ShotForm = "Pizza", Blade = rgb(255, 140, 45), Accent = rgb(225, 65, 50), Body = rgb(85, 175, 75), Material = M.SmoothPlastic },
	{ Id = "Mage_Boba", Slot = "Weapon", Class = "Mage", Name = "흑당 버블티 빨대", Pass = 2136594346, Robux = 349, Form = "Boba", ShotForm = "Boba", Blade = rgb(65, 42, 32), Accent = rgb(255, 165, 195), Body = rgb(238, 205, 160), Material = M.SmoothPlastic },
	{ Id = "Mage_Wand", Slot = "Weapon", Class = "Mage", Name = "마법소녀 별 요술봉", Pass = 2136534674, Robux = 399, Form = "StarWand", ShotForm = "StarCandy", Effect = "Idol", Style = "Star", Blade = rgb(255, 225, 110), Accent = rgb(255, 245, 250), Body = rgb(255, 125, 185), Material = M.Neon },

	-- 로벅스 판타지 무기: 오로라, 용암, 번개
	{ Id = "Warrior_Aurora", Slot = "Weapon", Class = "Warrior", Name = "오로라 검", Pass = 2136185541, Robux = 599, Style = "Aurora", Blade = rgb(120, 255, 210), Accent = rgb(235, 245, 255), Body = rgb(40, 50, 90), Material = M.Neon },
	{ Id = "Archer_Aurora", Slot = "Weapon", Class = "Archer", Name = "오로라 활", Pass = 2136410526, Robux = 599, Style = "Aurora", Blade = rgb(120, 255, 210), Accent = rgb(235, 245, 255), Body = rgb(120, 255, 210), Material = M.Neon },
	{ Id = "Rogue_Aurora", Slot = "Weapon", Class = "Rogue", Name = "오로라 단검", Pass = 2136175855, Robux = 599, Style = "Aurora", Blade = rgb(120, 255, 210), Accent = rgb(235, 245, 255), Body = rgb(40, 50, 90), Material = M.Neon },
	{ Id = "Mage_Aurora", Slot = "Weapon", Class = "Mage", Name = "오로라 지팡이", Pass = 2136554527, Robux = 599, Style = "Aurora", Blade = rgb(120, 255, 210), Accent = rgb(235, 245, 255), Body = rgb(40, 50, 90) },
	{ Id = "Warrior_Lava", Slot = "Weapon", Class = "Warrior", Name = "용암 대검", Pass = 2136566426, Robux = 399, Style = "Fire", Blade = rgb(255, 100, 30), Accent = rgb(60, 45, 45), Body = rgb(45, 35, 35), Material = M.Neon },
	{ Id = "Archer_Thunder", Slot = "Weapon", Class = "Archer", Name = "번개 활", Pass = 2136372900, Robux = 399, Style = "Thunder", Blade = rgb(255, 240, 120), Accent = rgb(60, 60, 110), Body = rgb(255, 235, 100), Material = M.Neon },
	{ Id = "Rogue_Shadow", Slot = "Weapon", Class = "Rogue", Name = "그림자 단검", Pass = 2136129654, Robux = 399, Style = "Dark", Blade = rgb(150, 60, 255), Accent = rgb(35, 25, 50), Body = rgb(25, 20, 35), Material = M.Neon },
	{ Id = "Mage_Star", Slot = "Weapon", Class = "Mage", Name = "별빛 지팡이", Pass = 2136532542, Robux = 399, Style = "Star", Blade = rgb(255, 235, 140), Accent = rgb(150, 130, 255), Body = rgb(45, 40, 90) },

	-- 방패 (전사만 듭니다)
	{ Id = "Shield_Stop", Slot = "Shield", Name = "정지 표지판 방패", Pass = 2135967934, Robux = 199, Shape = "StopSign", Body = rgb(215, 45, 45), Accent = rgb(245, 245, 248) },
	{ Id = "Shield_Tambourine", Slot = "Shield", Name = "네온 응원 탬버린", Pass = 2136514707, Robux = 249, Shape = "Tambourine", Style = "Aurora", Body = rgb(255, 95, 205), Accent = rgb(255, 225, 95), Material = M.Neon },
	{ Id = "Shield_Dragon", Slot = "Shield", Name = "용의 방패", Pass = 2136239472, Robux = 249, Style = "Fire", Body = rgb(120, 25, 25), Accent = rgb(255, 170, 60) },
	{ Id = "Shield_Crystal", Slot = "Shield", Name = "수정 방패", Pass = 2136526645, Robux = 249, Style = "Star", Body = rgb(130, 200, 255), Accent = rgb(235, 245, 255), Material = M.Glass },
	{ Id = "Shield_Aurora", Slot = "Shield", Name = "오로라 방패", Pass = 2136464914, Robux = 449, Style = "Aurora", Body = rgb(120, 255, 210), Accent = rgb(40, 50, 90), Material = M.Neon },

	-- 모자
	{ Id = "Hat_Knight", Slot = "Hat", Name = "기사 투구", Pass = 2136620356, Robux = 149, Shape = "Helmet", Main = rgb(175, 180, 195), Accent = rgb(190, 40, 40) },
	{ Id = "Hat_Wizard", Slot = "Hat", Name = "대마법사 모자", Pass = 2136051884, Robux = 149, Shape = "Wizard", Main = rgb(65, 50, 135), Accent = rgb(255, 215, 90) },
	{ Id = "Hat_Crown", Slot = "Hat", Name = "왕의 왕관", Pass = 2136081832, Robux = 299, Shape = "Crown", Main = rgb(255, 205, 80), Accent = rgb(230, 50, 80), Style = "Star" },
	{ Id = "Hat_Horns", Slot = "Hat", Name = "악마의 뿔", Pass = 2136069840, Robux = 249, Shape = "Horns", Main = rgb(60, 20, 30), Accent = rgb(255, 70, 40) },
	{ Id = "Hat_Tiara", Slot = "Hat", Name = "반짝 티아라", Pass = 2135987952, Robux = 249, Shape = "Tiara", Main = rgb(255, 235, 245), Accent = rgb(255, 130, 190), Style = "Star" },
	{ Id = "Hat_Bandana", Slot = "Hat", Name = "선원 두건", Gold = 400, Shape = "Bandana", Main = rgb(200, 45, 50), Accent = rgb(255, 245, 235) },
	{ Id = "Hat_Ribbon", Slot = "Hat", Name = "분홍 리본", Gold = 400, Shape = "Ribbon", Main = rgb(255, 140, 185), Accent = rgb(255, 245, 250) },

	-- 옷
	{ Id = "Armor_Knight", Slot = "Armor", Name = "왕실 기사 갑옷", Pass = 2136390762, Robux = 349, Shape = "Plate", Main = rgb(180, 185, 200), Accent = rgb(220, 175, 80) },
	{ Id = "Armor_Dragon", Slot = "Armor", Name = "용비늘 갑옷", Pass = 2136027970, Robux = 499, Shape = "Plate", Main = rgb(95, 25, 30), Accent = rgb(255, 140, 50), Style = "Fire" },
	{ Id = "Armor_Princess", Slot = "Armor", Name = "공주님 드레스", Pass = 2136205502, Robux = 399, Shape = "Dress", Long = true, Main = rgb(255, 165, 200), Accent = rgb(255, 215, 120), Style = "Star" },
	{ Id = "Armor_Fairy", Slot = "Armor", Name = "요정 날개 드레스", Pass = 2136223382, Robux = 499, Shape = "Dress", Wings = true, Main = rgb(190, 165, 255), Accent = rgb(130, 235, 225), Style = "Star" },
	{ Id = "Armor_SkyDress", Slot = "Armor", Name = "하늘 리본 원피스", Gold = 800, Shape = "Dress", Main = rgb(140, 205, 255), Accent = rgb(255, 120, 165) },
	{ Id = "Armor_BearHood", Slot = "Armor", Name = "곰돌이 후드티", Gold = 800, Shape = "Hoodie", Main = rgb(165, 115, 75), Accent = rgb(250, 225, 190) },
	{ Id = "Armor_Sailor", Slot = "Armor", Name = "줄무늬 선원 옷", Gold = 800, Shape = "Sailor", Main = rgb(245, 245, 248), Accent = rgb(45, 80, 150) },
	{ Id = "Armor_Robe", Slot = "Armor", Name = "별빛 로브", Pass = 2136269405, Robux = 399, Shape = "Robe", Main = rgb(45, 40, 100), Accent = rgb(255, 225, 130), Style = "Star" },

	-- 오라 (몸 전체 효과)
	{ Id = "Aura_Aurora", Slot = "Aura", Name = "오로라", Pass = 2136498814, Robux = 699, Style = "Aurora" },
	{ Id = "Aura_Fire", Slot = "Aura", Name = "불꽃", Pass = 2136594347, Robux = 449, Style = "Fire" },
	{ Id = "Aura_Thunder", Slot = "Aura", Name = "번개", Pass = 2136293139, Robux = 449, Style = "Thunder" },
	{ Id = "Aura_Dark", Slot = "Aura", Name = "어둠", Pass = 2136618479, Robux = 449, Style = "Dark" },
	{ Id = "Aura_Master", Slot = "Aura", Name = "모험 정복자의 빛", QuestReward = true, Style = "Star" },

	-- 처치 효과 (적을 쓰러뜨렸을 때 터지는 피니시 연출)
	{ Id = "Finisher_Firework", Slot = "Finisher", Name = "콘서트 폭죽 피날레", Pass = 2136435248, Robux = 249, Shape = "Firework", Style = "Aurora", Main = rgb(255, 95, 205), Accent = rgb(95, 245, 255) },
	{ Id = "Finisher_Tomb", Slot = "Finisher", Name = "돌무덤 비석 쾅!", Pass = 2136464915, Robux = 199, Shape = "Tomb", Main = rgb(140, 142, 150), Accent = rgb(225, 195, 90) },
	{ Id = "Finisher_Coin", Slot = "Finisher", Name = "황금 코인 분수", Draw = "Epic", Shape = "Coin", Style = "Star", Main = rgb(255, 205, 65), Accent = rgb(255, 245, 190) },
	{ Id = "Finisher_Meteor", Slot = "Finisher", Name = "은하수 빛기둥", Draw = "Legendary", Shape = "Meteor", Style = "Galaxy", Main = rgb(155, 110, 255), Accent = rgb(115, 235, 255) },

	-- 뽑기: 전설
	{ Id = "Warrior_Galaxy", Slot = "Weapon", Class = "Warrior", Name = "은하 검", Draw = "Legendary", Form = "Great", Blade = rgb(150, 110, 255), Accent = rgb(120, 230, 255), Body = rgb(30, 25, 70), Effect = "Galaxy", Style = "Galaxy", Material = M.Neon },
	{ Id = "Archer_Galaxy", Slot = "Weapon", Class = "Archer", Name = "은하 활", Draw = "Legendary", Form = "Wing", Blade = rgb(150, 110, 255), Accent = rgb(120, 230, 255), Body = rgb(150, 110, 255), Effect = "Galaxy", Style = "Galaxy", Material = M.Neon },
	{ Id = "Rogue_Galaxy", Slot = "Weapon", Class = "Rogue", Name = "은하 단검", Draw = "Legendary", Form = "Sickle", Blade = rgb(150, 110, 255), Accent = rgb(120, 230, 255), Body = rgb(30, 25, 70), Effect = "Galaxy", Style = "Galaxy", Material = M.Neon },
	{ Id = "Rogue_Card", Slot = "Weapon", Class = "Rogue", Name = "조커의 네온 카드", Draw = "Legendary", Form = "Card", ShotForm = "Card", Blade = rgb(245, 245, 255), Accent = rgb(255, 75, 165), Body = rgb(40, 30, 70), Effect = "Galaxy", Style = "Galaxy", Material = M.Neon },
	{ Id = "Mage_Galaxy", Slot = "Weapon", Class = "Mage", Name = "은하 지팡이", Draw = "Legendary", Form = "Ring", Blade = rgb(150, 110, 255), Accent = rgb(120, 230, 255), Body = rgb(30, 25, 70), Effect = "Galaxy", Style = "Galaxy", Material = M.Neon },
	{ Id = "Warrior_Inferno", Slot = "Weapon", Class = "Warrior", Name = "염룡 대검", Draw = "Legendary", Form = "Great", Effect = "Inferno", Blade = rgb(255, 110, 35), Accent = rgb(255, 215, 90), Body = rgb(70, 20, 15), Style = "Fire", Material = M.Neon },
	{ Id = "Archer_Phoenix", Slot = "Weapon", Class = "Archer", Name = "불사조 활", Draw = "Legendary", Form = "Wing", Effect = "Phoenix", Blade = rgb(255, 90, 45), Accent = rgb(255, 205, 80), Body = rgb(200, 45, 25), Style = "Fire", Material = M.Neon },
	{ Id = "Rogue_Raven", Slot = "Weapon", Class = "Rogue", Name = "까마귀 단검", Draw = "Legendary", Form = "Sickle", Effect = "Raven", Blade = rgb(70, 45, 105), Accent = rgb(175, 90, 255), Body = rgb(25, 18, 35), Style = "Dark" },
	{ Id = "Rogue_Storm", Slot = "Weapon", Class = "Rogue", Name = "뇌전 단검", Draw = "Legendary", Effect = "Storm", Blade = rgb(140, 205, 255), Accent = rgb(255, 245, 150), Body = rgb(35, 45, 80), Style = "Thunder", Material = M.Neon },
	{ Id = "Mage_Inferno", Slot = "Weapon", Class = "Mage", Name = "화염룡 지팡이", Draw = "Legendary", Form = "Dragon", Effect = "Inferno", Blade = rgb(255, 120, 35), Accent = rgb(150, 35, 25), Body = rgb(60, 22, 18), Style = "Fire" },
	{ Id = "Mage_Storm", Slot = "Weapon", Class = "Mage", Name = "천둥 지팡이", Draw = "Legendary", Form = "Bolt", Effect = "Storm", Blade = rgb(140, 205, 255), Accent = rgb(255, 245, 130), Body = rgb(40, 50, 95), Style = "Thunder" },
	{ Id = "Pirate_Galaxy", Slot = "Weapon", Class = "Pirate", Name = "은하 해적 세트", Draw = "Legendary", Blade = rgb(150, 110, 255), Accent = rgb(120, 230, 255), Body = rgb(30, 25, 70), Effect = "Galaxy", Style = "Galaxy", Material = M.Neon },
	{ Id = "Pirate_Kraken", Slot = "Weapon", Class = "Pirate", Name = "크라켄의 분노", Draw = "Legendary", Form = "Kraken", Effect = "Kraken", Blade = rgb(70, 230, 200), Accent = rgb(140, 70, 190), Body = rgb(60, 30, 85), Style = "Ocean", Material = M.Neon },
	{ Id = "Armor_Celestial", Slot = "Armor", Name = "천공의 갑옷", Draw = "Legendary", Shape = "Plate", Main = rgb(235, 238, 250), Accent = rgb(110, 200, 255), Style = "Galaxy" },
	{ Id = "Aura_Galaxy", Slot = "Aura", Name = "은하수", Draw = "Legendary", Style = "Galaxy" },

	-- 뽑기: 영웅
	{ Id = "Warrior_Hammer", Slot = "Weapon", Class = "Warrior", Name = "노란 뿅망치", Draw = "Epic", Form = "ToyHammer", Blade = rgb(255, 215, 55), Accent = rgb(235, 65, 65), Body = rgb(225, 55, 55), Material = M.SmoothPlastic },
	{ Id = "Archer_Cupid", Slot = "Weapon", Class = "Archer", Name = "큐피드 하트 활", Draw = "Epic", Form = "HeartBow", ShotForm = "Heart", Blade = rgb(255, 105, 160), Accent = rgb(255, 235, 245), Body = rgb(255, 140, 185), Style = "Blossom" },
	{ Id = "Mage_Traffic", Slot = "Weapon", Class = "Mage", Name = "뽑아 온 신호등", Draw = "Epic", Form = "Traffic", ShotForm = "Signal", Blade = rgb(255, 75, 75), Accent = rgb(255, 215, 65), Body = rgb(55, 58, 66), Material = M.Metal },
	{ Id = "Pirate_Banana", Slot = "Weapon", Class = "Pirate", Name = "바나나 권총", Draw = "Epic", Form = "Banana", ShotForm = "Banana", Blade = rgb(255, 220, 70), Accent = rgb(110, 80, 40), Body = rgb(255, 235, 130), Material = M.SmoothPlastic },
	{ Id = "Pirate_Anchor", Slot = "Weapon", Class = "Pirate", Name = "거대 닻과 꼬마 대포", Draw = "Epic", Form = "Anchor", Blade = rgb(95, 105, 125), Accent = rgb(225, 180, 80), Body = rgb(60, 62, 72) },
	{ Id = "Warrior_Blossom", Slot = "Weapon", Class = "Warrior", Name = "벚꽃 검", Draw = "Epic", Form = "Katana", Blade = rgb(255, 170, 205), Accent = rgb(255, 235, 240), Body = rgb(120, 60, 70), Style = "Blossom" },
	{ Id = "Archer_Blossom", Slot = "Weapon", Class = "Archer", Name = "벚꽃 활", Draw = "Epic", Form = "Wing", Blade = rgb(255, 170, 205), Accent = rgb(255, 235, 240), Body = rgb(255, 170, 205), Style = "Blossom" },
	{ Id = "Rogue_Blossom", Slot = "Weapon", Class = "Rogue", Name = "벚꽃 단검", Draw = "Epic", Form = "Sickle", Blade = rgb(255, 170, 205), Accent = rgb(255, 235, 240), Body = rgb(120, 60, 70), Style = "Blossom" },
	{ Id = "Mage_Blossom", Slot = "Weapon", Class = "Mage", Name = "벚꽃 지팡이", Draw = "Epic", Form = "Petal", Blade = rgb(255, 170, 205), Accent = rgb(255, 235, 240), Body = rgb(120, 60, 70), Style = "Blossom" },
	{ Id = "Shield_Wave", Slot = "Shield", Name = "파도 방패", Draw = "Epic", Style = "Ocean", Body = rgb(40, 130, 200), Accent = rgb(200, 245, 255), Material = M.Glass },
	{ Id = "Hat_Halo", Slot = "Hat", Name = "천사의 고리", Draw = "Epic", Shape = "Halo", Main = rgb(255, 235, 150), Accent = rgb(255, 255, 255), Style = "Star" },
	{ Id = "Hat_Fox", Slot = "Hat", Name = "여우 귀", Draw = "Epic", Shape = "Ears", Main = rgb(235, 125, 50), Accent = rgb(255, 240, 225) },
	{ Id = "Hat_Flower", Slot = "Hat", Name = "꽃 화관", Draw = "Epic", Shape = "Flower", Main = rgb(255, 150, 185), Accent = rgb(200, 165, 255), Style = "Blossom" },
	{ Id = "Hat_Captain", Slot = "Hat", Name = "붉은 선장 모자", Draw = "Epic", Shape = "Pirate", Main = rgb(150, 30, 40), Accent = rgb(255, 205, 80) },
	{ Id = "Armor_Captain", Slot = "Armor", Name = "선장 코트", Draw = "Epic", Shape = "Coat", Main = rgb(150, 30, 40), Accent = rgb(255, 205, 80) },
	{ Id = "Armor_BlossomDress", Slot = "Armor", Name = "벚꽃 드레스", Draw = "Epic", Shape = "Dress", Long = true, Main = rgb(255, 205, 220), Accent = rgb(235, 105, 150), Style = "Blossom" },
	{ Id = "Armor_Blossom", Slot = "Armor", Name = "벚꽃 무사 갑옷", Draw = "Epic", Shape = "Plate", Main = rgb(150, 45, 80), Accent = rgb(255, 190, 215), Style = "Blossom" },
	{ Id = "Aura_Blossom", Slot = "Aura", Name = "벚꽃잎", Draw = "Epic", Style = "Blossom" },
	{ Id = "Aura_Ocean", Slot = "Aura", Name = "물방울", Draw = "Epic", Style = "Ocean" },

	-- 뽑기: 희귀
	{ Id = "Shield_Pan", Slot = "Shield", Name = "무쇠 계란 프라이팬", Draw = "Rare", Shape = "Pan", Body = rgb(42, 42, 48), Accent = rgb(255, 200, 55), Material = M.Metal },
	{ Id = "Warrior_Candy", Slot = "Weapon", Class = "Warrior", Name = "사탕 검", Draw = "Rare", Form = "Stripe", Blade = rgb(255, 245, 250), Accent = rgb(255, 80, 110), Body = rgb(255, 130, 160), Material = M.SmoothPlastic },
	{ Id = "Archer_Candy", Slot = "Weapon", Class = "Archer", Name = "사탕 활", Draw = "Rare", Form = "Stripe", Blade = rgb(255, 245, 250), Accent = rgb(255, 80, 110), Body = rgb(255, 245, 250), Material = M.SmoothPlastic },
	{ Id = "Rogue_Candy", Slot = "Weapon", Class = "Rogue", Name = "사탕 단검", Draw = "Rare", Form = "Stripe", Blade = rgb(255, 245, 250), Accent = rgb(255, 80, 110), Body = rgb(255, 130, 160), Material = M.SmoothPlastic },
	{ Id = "Mage_Candy", Slot = "Weapon", Class = "Mage", Name = "사탕 지팡이", Draw = "Rare", Form = "Stripe", Blade = rgb(255, 245, 250), Accent = rgb(255, 80, 110), Body = rgb(255, 130, 160), Material = M.SmoothPlastic },
	{ Id = "Pirate_Candy", Slot = "Weapon", Class = "Pirate", Name = "사탕 해적칼", Draw = "Rare", Form = "Stripe", Blade = rgb(255, 245, 250), Accent = rgb(255, 80, 110), Body = rgb(255, 130, 160), Material = M.SmoothPlastic },
	{ Id = "Warrior_Gold", Slot = "Weapon", Class = "Warrior", Name = "황금 검", Draw = "Rare", Blade = rgb(255, 215, 95), Accent = rgb(255, 245, 200), Body = rgb(130, 85, 30) },
	{ Id = "Archer_Gold", Slot = "Weapon", Class = "Archer", Name = "황금 활", Draw = "Rare", Blade = rgb(255, 215, 95), Accent = rgb(255, 245, 200), Body = rgb(130, 85, 30) },
	{ Id = "Rogue_Gold", Slot = "Weapon", Class = "Rogue", Name = "황금 단검", Draw = "Rare", Blade = rgb(255, 215, 95), Accent = rgb(255, 245, 200), Body = rgb(130, 85, 30) },
	{ Id = "Mage_Gold", Slot = "Weapon", Class = "Mage", Name = "황금 지팡이", Draw = "Rare", Blade = rgb(255, 215, 95), Accent = rgb(255, 245, 200), Body = rgb(130, 85, 30) },
	{ Id = "Pirate_Gold", Slot = "Weapon", Class = "Pirate", Name = "황금 해적칼", Draw = "Rare", Blade = rgb(255, 215, 95), Accent = rgb(255, 245, 200), Body = rgb(130, 85, 30) },
	{ Id = "Warrior_Jungle", Slot = "Weapon", Class = "Warrior", Name = "정글 검", Draw = "Rare", Form = "Stripe", Blade = rgb(140, 175, 90), Accent = rgb(235, 200, 110), Body = rgb(75, 95, 50) },
	{ Id = "Archer_Jungle", Slot = "Weapon", Class = "Archer", Name = "정글 활", Draw = "Rare", Form = "Stripe", Blade = rgb(140, 175, 90), Accent = rgb(235, 200, 110), Body = rgb(140, 175, 90) },
	{ Id = "Rogue_Jungle", Slot = "Weapon", Class = "Rogue", Name = "정글 단검", Draw = "Rare", Form = "Stripe", Blade = rgb(140, 175, 90), Accent = rgb(235, 200, 110), Body = rgb(75, 95, 50) },
	{ Id = "Mage_Jungle", Slot = "Weapon", Class = "Mage", Name = "정글 지팡이", Draw = "Rare", Form = "Stripe", Blade = rgb(140, 175, 90), Accent = rgb(235, 200, 110), Body = rgb(75, 95, 50) },
	{ Id = "Pirate_Jungle", Slot = "Weapon", Class = "Pirate", Name = "정글 해적칼", Draw = "Rare", Form = "Stripe", Blade = rgb(140, 175, 90), Accent = rgb(235, 200, 110), Body = rgb(75, 95, 50) },
	{ Id = "Hat_Straw", Slot = "Hat", Name = "밀짚모자", Draw = "Rare", Shape = "Straw", Main = rgb(230, 200, 120), Accent = rgb(200, 60, 50) },
	{ Id = "Hat_Cat", Slot = "Hat", Name = "검은 고양이 귀", Draw = "Rare", Shape = "Ears", Main = rgb(40, 38, 48), Accent = rgb(255, 160, 185) },
	{ Id = "Shield_Candy", Slot = "Shield", Name = "사탕 방패", Draw = "Rare", Body = rgb(255, 130, 160), Accent = rgb(255, 245, 250), Material = M.SmoothPlastic },
	{ Id = "Hat_Bunny", Slot = "Hat", Name = "토끼 귀", Draw = "Rare", Shape = "Bunny", Main = rgb(255, 250, 252), Accent = rgb(255, 165, 195) },
	{ Id = "Armor_BunnyHood", Slot = "Armor", Name = "토끼 후드티", Draw = "Rare", Shape = "Hoodie", Main = rgb(255, 185, 205), Accent = rgb(255, 250, 252) },
	{ Id = "Armor_Strawberry", Slot = "Armor", Name = "딸기 원피스", Draw = "Rare", Shape = "Dress", Main = rgb(240, 75, 95), Accent = rgb(110, 185, 95) },
	{ Id = "Armor_Ranger", Slot = "Armor", Name = "숲지기 로브", Draw = "Rare", Shape = "Robe", Main = rgb(60, 100, 60), Accent = rgb(215, 185, 110) },
}

-- Chance: 이 등급이 나올 확률(%, 세 등급 합계 100). 같은 등급의 스킨 수로 나눠 갖습니다
-- Gems: 바로 살 때 보석 가격 (접근성 좋게 합리적 가격으로 조정), Back: 중복 획득 시 돌려주는 골드
Items.RarityOrder = { "Legendary", "Epic", "Rare" }
Items.Rarities = {
	Legendary = { Name = "전설", Chance = 2.0, Gems = 1400, Back = 1000, Color = rgb(255, 190, 70) },
	Epic = { Name = "영웅", Chance = 16.0, Gems = 480, Back = 180, Color = rgb(195, 125, 255) },
	Rare = { Name = "희귀", Chance = 82.0, Gems = 160, Back = 70, Color = rgb(105, 185, 255) },
}

-- 오늘의 특가: 날마다(한국 시간 아침 9시) 등급마다 하나씩 바뀌고, 그날 하루만 이만큼(%) 싸게 팝니다
Items.Deals = { Legendary = 30, Epic = 40, Rare = 50 }

-- 보석 묶음. Product: 크리에이터 대시보드에서 만든 개발자 상품 번호 (0이면 스튜디오에서만 공짜로 시험)
Items.Packs = {
	{ Id = "Gems_Small", Product = 3757916680, Gems = 100, Robux = 99 },
	{ Id = "Gems_Medium", Product = 3757916687, Gems = 340, Robux = 299 },
	{ Id = "Gems_Large", Product = 3757916698, Gems = 1250, Robux = 999 },
}

-- 돌림판 이용권. 번호를 만드는 방법은 보석 묶음과 같습니다
Items.Spins = {
	{ Id = "Spin_1", Product = 3757928712, Spins = 1, Robux = 49 },
	{ Id = "Spin_5", Product = 3757928721, Spins = 5, Robux = 199 },
}
Items.Products = { table.unpack(Items.Packs) }
table.move(Items.Spins, 1, #Items.Spins, #Items.Products + 1, Items.Products)

-- 대기실 돌림판 칸 (맨 위부터 시계 방향). Chance는 나올 확률(%, 모두 더해 100)이고 화면에도 그대로 보여 줍니다
-- Item: 정해진 물건, Back: 이미 가진 물건이면 대신 주는 보석, Draw: 그 등급 뽑기 스킨 가운데 하나 (중복이면 골드)
Items.Wheel = {
	{ Name = "거대 냉동 참치", Short = "참치!", Item = "Warrior_Tuna", Back = 300, Chance = 1, Color = rgb(240, 88, 165) },
	{ Name = "골드 100", Gold = 100, Chance = 24, Color = rgb(74, 70, 96) },
	{ Name = "보석 20", Gems = 20, Chance = 20, Color = rgb(60, 130, 190) },
	{ Name = "골드 300", Gold = 300, Chance = 22, Color = rgb(96, 90, 122) },
	{ Name = "영웅 스킨", Draw = "Epic", Chance = 3, Color = rgb(140, 80, 205) },
	{ Name = "보석 50", Gems = 50, Chance = 13, Color = rgb(60, 130, 190) },
	{ Name = "희귀 스킨", Draw = "Rare", Chance = 8, Color = rgb(60, 150, 110) },
	{ Name = "골드 800", Gold = 800, Chance = 9, Color = rgb(190, 140, 50) },
}

Items.ById = {}
for _, item in Items.List do
	Items.ById[item.Id] = item
end

-- 뽑기 상자에 든 것. 같은 등급끼리는 확률이 똑같습니다
Items.Pool = {}
Items.Legendaries = {}
do
	local count = {}
	for _, item in Items.List do
		if item.Draw then
			table.insert(Items.Pool, item)
			count[item.Draw] = (count[item.Draw] or 0) + 1
			if item.Draw == "Legendary" then
				table.insert(Items.Legendaries, item)
			end
		end
	end
	for _, item in Items.Pool do
		item.Gems = Items.Rarities[item.Draw].Gems
		item.Chance = Items.Rarities[item.Draw].Chance / count[item.Draw]
	end
end

-- 그날(86400초로 나눈 날짜 번호)의 특가 물건 세 개. 서버와 화면이 같은 답을 얻습니다
local dealDay, dealList = -1, {}
function Items.deals(day: number): { any }
	if day ~= dealDay then
		dealDay, dealList = day, {}
		for _, rarity in Items.RarityOrder do
			local list = {}
			for _, item in Items.Pool do
				if item.Draw == rarity then
					table.insert(list, item)
				end
			end
			table.insert(dealList, list[day * 11 % #list + 1]) -- 비슷한 것이 이어지지 않게 11칸씩 건너뜁니다
		end
	end
	return dealList
end

-- 그날의 보석 가격과 할인율(%). 특가가 아니면 할인율은 nil
function Items.price(item, day: number): (number, number?)
	if table.find(Items.deals(day), item) then
		local off = Items.Deals[item.Draw]
		return math.floor(item.Gems * (100 - off) / 100), off
	end
	return item.Gems, nil
end

function Items.roll(rng: Random, forceLegendary: boolean?)
	if forceLegendary and #Items.Legendaries > 0 then
		return Items.Legendaries[rng:NextInteger(1, #Items.Legendaries)]
	end
	local at = rng:NextNumber() * 100
	for _, item in Items.Pool do
		at -= item.Chance
		if at < 0 then
			return item
		end
	end
	return Items.Pool[#Items.Pool]
end

-- 돌림판을 돌려 칸 번호를 고릅니다
function Items.spin(rng: Random): number
	local at = rng:NextNumber() * 100
	for i, prize in Items.Wheel do
		at -= prize.Chance
		if at < 0 then
			return i
		end
	end
	return 2
end

-- 그 등급의 뽑기 스킨 하나
function Items.rollRarity(rng: Random, rarity: string)
	local list = {}
	for _, item in Items.Pool do
		if item.Draw == rarity then
			table.insert(list, item)
		end
	end
	return list[rng:NextInteger(1, #list)]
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
		Finisher = equipped.Finisher,
	}
end

return Items
