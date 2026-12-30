-- 솔로 모험(RPG) 설정: 챕터·웨이브·보스, 직업별 3단계 퀘스트, 모험 전용 이동기(F)·각성 스킬
local AdventureConfig = {}

-- 모험 숙련도 레벨(최대 10레벨, 모험 안에서만 체력·공격력이 성장)
AdventureConfig.MaxLevel = 10
AdventureConfig.KillsPerLevel = 8 -- 적 8마리 처치마다 해당 직업 모험 레벨 +1
AdventureConfig.ReviveGems = 15
AdventureConfig.ReviveGold = 150
AdventureConfig.InstantAwakeGems = 120 -- 퀘스트 없이 해당 직업 모험 스킬 즉시 해금 가격

AdventureConfig.Chapters = {
	{
		Id = 1,
		Name = "1장 · 왕성 탈환 작전",
		Map = "Castle",
		Recommended = "입문 (Lv.1+)",
		Desc = "타락한 철갑 기사단장이 점령한 왕의 성을 되찾으세요.",
		Gold = 120,
		FirstBonus = 200,
		Waves = {
			{ Title = "1웨이브: 성문 수비대", Foes = { { Class = "Warrior", Name = "해골 보병", Scale = 0.95, HpMul = 0.7 }, { Class = "Warrior", Name = "해골 보병", Scale = 0.95, HpMul = 0.7 }, { Class = "Archer", Name = "왕성 석궁병", Scale = 0.95, HpMul = 0.75 } } },
			{ Title = "2웨이브: 안뜰 매복조", Foes = { { Class = "Rogue", Name = "그림자 척후병", Scale = 1, HpMul = 0.85 }, { Class = "Rogue", Name = "그림자 척후병", Scale = 1, HpMul = 0.85 }, { Class = "Mage", Name = "타락한 마도병", Scale = 1, HpMul = 0.85 } } },
			{ Title = "보스전: 타락한 철갑 기사단장!", Boss = true, Foes = { { Class = "Warrior", Name = "★ 타락한 철갑 기사단장", Scale = 1.45, HpMul = 2.6, DmgMul = 1.15, Boss = true }, { Class = "Archer", Name = "친위 궁수", Scale = 0.95, HpMul = 0.7 } } },
		},
	},
	{
		Id = 2,
		Name = "2장 · 협곡의 모래폭풍",
		Map = "Desert",
		Recommended = "중급 (Lv.3+)",
		Desc = "오아시스 협곡 절벽을 누비는 그림자 군주 일당을 소탕하세요.",
		Gold = 180,
		FirstBonus = 300,
		Waves = {
			{ Title = "1웨이브: 사막 약탈단", Foes = { { Class = "Rogue", Name = "모래 약탈자", Scale = 1, HpMul = 0.85 }, { Class = "Rogue", Name = "모래 약탈자", Scale = 1, HpMul = 0.85 }, { Class = "Archer", Name = "협곡 저격수", Scale = 1, HpMul = 0.85 }, { Class = "Warrior", Name = "사막 방패병", Scale = 1.05, HpMul = 0.9 } } },
			{ Title = "2웨이브: 유적 수호 주술사", Foes = { { Class = "Mage", Name = "열사의 주술사", Scale = 1.05, HpMul = 0.95 }, { Class = "Mage", Name = "열사의 주술사", Scale = 1.05, HpMul = 0.95 }, { Class = "Rogue", Name = "암살 추격자", Scale = 1, HpMul = 0.9 }, { Class = "Archer", Name = "협곡 명사수", Scale = 1, HpMul = 0.9 } } },
			{ Title = "보스전: 오아시스 그림자 군주!", Boss = true, Foes = { { Class = "Rogue", Name = "★ 오아시스 그림자 군주", Scale = 1.4, HpMul = 3.1, DmgMul = 1.25, Boss = true }, { Class = "Rogue", Name = "군주의 호위암살자", Scale = 1, HpMul = 0.85 }, { Class = "Mage", Name = "사막 비술사", Scale = 1, HpMul = 0.85 } } },
		},
	},
	{
		Id = 3,
		Name = "3장 · 만년설의 마탑",
		Map = "Snow",
		Recommended = "상급 (Lv.5+)",
		Desc = "눈보라 설산 정상에서 혹한의 대마도사를 물리치세요.",
		Gold = 260,
		FirstBonus = 450,
		Waves = {
			{ Title = "1웨이브: 서리 수호대", Foes = { { Class = "Warrior", Name = "빙결 중갑병", Scale = 1.1, HpMul = 1.05 }, { Class = "Warrior", Name = "빙결 중갑병", Scale = 1.1, HpMul = 1.05 }, { Class = "Archer", Name = "설산 서리궁수", Scale = 1, HpMul = 1.0 }, { Class = "Archer", Name = "설산 서리궁수", Scale = 1, HpMul = 1.0 } } },
			{ Title = "2웨이브: 마탑 정예 결사대", Foes = { { Class = "Mage", Name = "혹한의 마도사", Scale = 1.08, HpMul = 1.1 }, { Class = "Mage", Name = "혹한의 마도사", Scale = 1.08, HpMul = 1.1 }, { Class = "Rogue", Name = "설원 암살자", Scale = 1.05, HpMul = 1.05 }, { Class = "Warrior", Name = "서리 집행관", Scale = 1.12, HpMul = 1.15 } } },
			{ Title = "최종 보스: 눈보라 대마도사!", Boss = true, Foes = { { Class = "Mage", Name = "★ 눈보라 대마도사", Scale = 1.5, HpMul = 4.0, DmgMul = 1.35, Boss = true }, { Class = "Warrior", Name = "얼음 골렘 수호병", Scale = 1.2, HpMul = 1.15 }, { Class = "Archer", Name = "빙하 저격수", Scale = 1, HpMul = 0.95 } } },
		},
	},
}

-- 직업별 모험 전용 성장 스킬과 3단계 마스터리 퀘스트
AdventureConfig.Classes = {
	Warrior = {
		Move = { Name = "영웅의 도약", Cooldown = 6, Desc = "전방으로 높이 도약해 착지 지점 적들에게 28 피해와 기절을 줍니다." },
		Awake = { Name = "검기 폭발 & 흡혈", Desc = "3타 베기마다 전방으로 황금 검기를 날리고, 적 처치 시 체력을 18 회복합니다." },
		Quests = {
			{ Stat = "special", Need = 5, Title = "방패 막기로 적의 공격 5회 방어", Reward = "모험 이동기 [F: 영웅의 도약] 해금" },
			{ Stat = "kills", Need = 15, Title = "전사로 모험 적 15마리 처치", Reward = "모험 각성 [검기 폭발 & 흡혈] 해금" },
			{ Stat = "bosses", Need = 2, Title = "전사로 모험 보스 2회 처치", Reward = "명예 오라 [모험 정복자의 빛] 영구 획득" },
		},
	},
	Archer = {
		Move = { Name = "질풍 공중 도약", Cooldown = 4.5, Desc = "이동 방향으로 재빠르게 공중 도약하며 2.5초간 이동속도가 빨라집니다." },
		Awake = { Name = "삼연사 멀티샷", Desc = "활을 쏠 때 좌우 보조 화살 2발이 함께 날아가 다수의 적을 제압합니다." },
		Quests = {
			{ Stat = "special", Need = 5, Title = "활로 적 머리(헤드샷) 5회 명중", Reward = "모험 이동기 [F: 질풍 공중 도약] 해금" },
			{ Stat = "kills", Need = 15, Title = "궁수로 모험 적 15마리 처치", Reward = "모험 각성 [삼연사 멀티샷] 해금" },
			{ Stat = "bosses", Need = 2, Title = "궁수로 모험 보스 2회 처치", Reward = "명예 오라 [모험 정복자의 빛] 영구 획득" },
		},
	},
	Rogue = {
		Move = { Name = "그림자 밟기", Cooldown = 5, Desc = "가장 가까운 적의 등 뒤로 즉시 순간이동해 백스탭 기회를 잡고 투척 대기시간을 초기화합니다." },
		Awake = { Name = "연쇄 충격 칼날", Desc = "단검·표창 명중 시 주변 적에게 튕기는 충격 피해가 추가되고 처치 시 체력을 12 회복합니다." },
		Quests = {
			{ Stat = "special", Need = 5, Title = "단검으로 적 등 뒤(백스탭) 5회 명중", Reward = "모험 이동기 [F: 그림자 밟기] 해금" },
			{ Stat = "kills", Need = 15, Title = "도적으로 모험 적 15마리 처치", Reward = "모험 각성 [연쇄 충격 칼날] 해금" },
			{ Stat = "bosses", Need = 2, Title = "도적으로 모험 보스 2회 처치", Reward = "명예 오라 [모험 정복자의 빛] 영구 획득" },
		},
	},
	Mage = {
		Move = { Name = "서리 연속 점멸", Cooldown = 4.5, Desc = "전방으로 빠르게 순간이동하며 주변 적들에게 냉기 피해와 감속을 겁니다." },
		Awake = { Name = "삼중 비전 과충전", Desc = "화염구 폭발 범위가 커지고 얼음 덩어리가 3갈래로 나가며 처치 시 체력을 12 회복합니다." },
		Quests = {
			{ Stat = "special", Need = 8, Title = "화염 폭발 또는 얼음 덩어리로 적 8회 타격", Reward = "모험 이동기 [F: 서리 연속 점멸] 해금" },
			{ Stat = "kills", Need = 15, Title = "마법사로 모험 적 15마리 처치", Reward = "모험 각성 [삼중 비전 과충전] 해금" },
			{ Stat = "bosses", Need = 2, Title = "마법사로 모험 보스 2회 처치", Reward = "명예 오라 [모험 정복자의 빛] 영구 획득" },
		},
	},
}

function AdventureConfig.levelOf(kills: number): number
	return math.clamp(1 + (kills // AdventureConfig.KillsPerLevel), 1, AdventureConfig.MaxLevel)
end

return AdventureConfig
