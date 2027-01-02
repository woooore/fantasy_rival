-- 밸런스 수치는 전부 여기에 있습니다. 숫자만 바꾸면 게임에 바로 반영됩니다.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = {}

Config.Match = {
	WinsNeeded = 3, -- 먼저 3라운드 이기면 승리
	MaxRounds = 7,
	RoundTime = 100,
	VoteTime = 7, -- 입장한 뒤 맵 투표 시간
	PickTime = 10, -- 라운드 사이에 직업과 옷을 바꾸는 시간
	Countdown = 3,
}

Config.PartyMax = 6 -- 파티 최대 인원. 친구끼리 3대3까지 꽉 채울 수 있습니다

-- 개인전: 모두가 서로 적. 쓰러져도 잠시 뒤 다시 나옵니다
Config.FreeForAll = {
	Players = 6, -- 사람이 모자라면 이 수까지 봇으로 채움
	KillsToWin = 10, -- 먼저 이만큼 쓰러뜨리면 승리
	Time = 180,
	Respawn = 4,
	Protect = 1.5, -- 다시 나온 직후 피해를 안 받는 시간
	GatherTime = 20, -- 두 명 이상 모이고 이만큼 지나면 봇을 채워 시작
}

Config.PracticeDownTimeout = 60 -- 연습 중 쓰러진 채 방치 시 대기실 복귀 시간(초)

-- 게임 안에서만 쓰는 무료 골드
Config.Economy = {
	StartGold = 200,
	DailyGift = 100,
	FirstQuestGems = 80, -- 모험에서 첫 퀘스트를 끝냈을 때 한 번만 (오늘의 특가 희귀 스킨 하나 값)
	-- Round: 라운드 승리마다, Win: 최종 승리, Finish: 지거나 비겨도 끝까지 했을 때
	PVP = { Round = 10, Win = 60, Finish = 20 },
	FFA = { Kill = 3, Rank = { 50, 30, 20 }, Finish = 10 }, -- 개인전: 처치마다, 1~3등, 나머지
	Practice = { Easy = 1, Normal = 2, Hard = 3 }, -- 연습에서 봇을 쓰러뜨릴 때마다 (난이도별)
}

-- 뽑기 가격. 확률과 스킨 목록은 Items.luau에 있습니다. 무료 뽑기는 하루에 한 번, Pity 횟수마다 전설 확정
Config.Draw = { Gold = 300, Gems = 50, Gems10 = 450, Pity = 30 }

Config.Slots = { "Primary", "Secondary", "Skill1", "Skill2" }

-- 이동속도. 붙어서 싸우는 전사만 조금 빠릅니다
Config.Speed = { Warrior = 21.6, Archer = 19.8, Rogue = 19.8, Mage = 19.8, Pirate = 19.8 }
Config.LobbySpeed = 24 -- 대기실에서 걷는 속도

Config.Order = { "Warrior", "Archer", "Rogue", "Mage", "Pirate" }
-- 아래 Classes에 OpensAt(공개 시각)이 있는 직업은 그때까지 "공개 예정"이라 봇전과 과녁 연습에서만 고를 수 있습니다
-- 시각이 되면 게임을 다시 올리지 않아도 대결과 모험에 저절로 열립니다 (Config.isSoon)

Config.Classes = {
	Warrior = {
		Name = "전사",
		Desc = "칼과 방패. 공격을 막고 땅을 내려칩니다.",
		Color = Color3.fromRGB(214, 84, 70),
		Health = 140,
		Slots = {
			Primary = {
				Kind = "Sword", Name = "베기",
				Damage = { 12, 12, 18 }, -- 3연속 공격
				Interval = { 0.55, 0.55, 0.9 },
				Windup = 0.16, Swing = 0.18, Range = 9.5, ArcDegrees = 110, ComboReset = 1.3,
			},
			Secondary = {
				Kind = "Shield", Name = "방패 막기",
				Reduction = 0.8, -- 정면 피해 80% 감소
				MaxGuard = 60, Regen = 12, RegenDelay = 1.5,
				BreakTime = 4, BreakStun = 0.6, SpeedMul = 0.65, ArcDegrees = 140,
			},
			Skill1 = {
				Kind = "Charge", Name = "방패 돌진", Cooldown = 7.5,
				Damage = 10, Speed = 65, Duration = 0.42, Stun = 0.6, HitRadius = 5,
			},
			Skill2 = {
				Kind = "Slam", Name = "대지 강타", Cooldown = 12,
				Damage = 20, Radius = 11, Windup = 0.35, SlowMul = 0.6, SlowTime = 1.5,
			},
		},
	},
	Archer = {
		Name = "궁수",
		Desc = "높이 뛰어올라 멀리서 쏘고, 폭탄 화살로 주변까지 터뜨립니다.",
		Color = Color3.fromRGB(88, 170, 96),
		Health = 100,
		Slots = {
			Primary = {
				Kind = "Bow", Name = "활쏘기",
				DrawTime = 0.9, Interval = 0.35,
				MinDamage = 9, MaxDamage = 30, MinSpeed = 110, MaxSpeed = 230,
				HeadMul = 1.25, SpeedMul = 0.6,
			},
			Secondary = {
				Kind = "Bash", Name = "활 후려치기", Cooldown = 0.65,
				Damage = 12, Windup = 0.1, Swing = 0.15, Range = 6.5, ArcDegrees = 100,
			},
			Skill1 = {
				-- 움직이는 방향으로 아주 높이 뜁니다. 성벽이나 지붕까지 갈 수 있습니다
				Kind = "SuperJump", Name = "슈퍼 점프", Cooldown = 9,
				Up = 102, Speed = 44, Duration = 0.9,
			},
			Skill2 = {
				-- 맞거나 땅에 닿으면 터집니다. 적의 Near 안쪽을 스쳐 지나가도 터져서, 조금 빗나가도 피해가 들어갑니다
				Kind = "BombArrow", Name = "폭탄 화살", Cooldown = 8,
				Damage = 22, Splash = 16, SplashRadius = 10, Near = 5, Speed = 190,
			},
		},
	},
	Rogue = {
		Name = "도적",
		Desc = "표창과 단검을 던집니다. 빠르게 달리며 벽을 탑니다.",
		Color = Color3.fromRGB(150, 100, 200),
		Health = 90,
		Slots = {
			-- 하나를 던지면 그 Cooldown 동안 단검과 표창을 모두 못 던집니다. 번갈아 던져도 더 빨라지지 않습니다
			Primary = {
				Kind = "Throw", Shot = "Dagger", Name = "단검 던지기", Cooldown = 1,
				Damage = 13, Speed = 135, Gravity = 18, HeadMul = 1.25,
				BackMul = 1.3, -- 등을 맞히면 피해 증가
			},
			Secondary = {
				Kind = "Throw", Shot = "Shuriken", Name = "표창", Cooldown = 0.6,
				Damage = 6, Speed = 150, Gravity = 10, HeadMul = 1.25,
			},
			Skill1 = {
				-- 켜져 있는 동안 두 배로 달리고, 벽 쪽으로 가면 벽을 타고 올라갑니다. Cooldown은 효과가 끝난 뒤부터 셉니다
				Kind = "Climb", Name = "그림자 질주", Cooldown = 12, Duration = 5, Speed = 28, SpeedMul = 2,
			},
			Skill2 = {
				-- 표창과 단검을 번갈아 부채꼴로 한꺼번에 던집니다
				Kind = "Fan", Name = "칼날 폭풍", Cooldown = 10,
				Damage = { Shuriken = 5, Dagger = 8 }, Speed = 140, Gravity = 12, Count = 5, SpreadDegrees = 7,
				Recover = 0.6, -- 쓴 뒤 단검과 표창을 다시 던질 때까지
			},
		},
	},
	Mage = {
		Name = "마법사",
		Desc = "폭발하는 마법과 투명 변신. 체력이 가장 약합니다.",
		Color = Color3.fromRGB(80, 140, 230),
		Health = 85,
		Slots = {
			Primary = {
				Kind = "Fireball", Name = "화염구", Cooldown = 0.95,
				Damage = 18, Splash = 9, SplashRadius = 7, Speed = 100, Gravity = 0, Windup = 0.18,
			},
			Secondary = {
				-- 안 보일 뿐 공격은 그대로 맞습니다. 공격하면 바로 풀립니다
				Kind = "Vanish", Name = "투명 변신", Cooldown = 14, Duration = 4, SpeedMul = 1.15,
			},
			Skill1 = { Kind = "Blink", Name = "순간이동", Cooldown = 9, Distance = 24 },
			Skill2 = {
				-- 크고 느린 얼음 덩어리. 맞으면 3초 동안 절반 속도가 됩니다
				Kind = "IceBall", Name = "얼음 덩어리", Cooldown = 10,
				Damage = 16, Speed = 70, Gravity = 8, Radius = 1.7, Windup = 0.25, SlowMul = 0.5, SlowTime = 3,
			},
		},
	},
	Pirate = {
		OpensAt = 1798974000, -- 2027년 1월 3일 저녁 8시 (한국 시간). 1970년부터 센 초. 스튜디오에서는 시험할 수 있게 늘 열려 있습니다
		Name = "해적",
		Desc = "리볼버와 해적칼. 밧줄로 날아다니고 갈고리로 끌어옵니다.",
		Color = Color3.fromRGB(190, 60, 60),
		Health = 105,
		Slots = {
			-- 총과 칼은 서로 잠깐 쉬게 합니다 (SwordRest, GunRest). 둘을 같이 눌러도 피해가 두 배가 되지 않습니다
			Primary = {
				Kind = "Gun", Name = "리볼버",
				Damage = 10, Interval = 0.45, Speed = 320, HeadMul = 1.25,
				Mag = 6, Reload = 1.6, -- 여섯 발을 다 쏘면 장전
				IdleReload = 2.5, -- 이만큼 안 쏘면 저절로 채움
				SwordRest = 0.45,
			},
			Secondary = {
				Kind = "Cutlass", Name = "해적칼", Cooldown = 0.7,
				Damage = 14, Windup = 0.14, Swing = 0.16, Range = 7.5, ArcDegrees = 110, GunRest = 0.7,
			},
			Skill1 = {
				-- 조준한 곳에 밧줄을 걸고 날아갑니다. 공중에서 SkyHeight보다 높은 곳에 걸면 그 위로 Over만큼 더 솟아오릅니다
				Kind = "Rope", Name = "밧줄 타기", Cooldown = 8, Range = 75, Speed = 85, Throw = 0.1,
				SkyHeight = 8, Over = 14, MaxUp = 140,
				Miss = 1, -- 아무 데도 안 걸렸을 때의 대기시간
			},
			Skill2 = {
				-- 맞은 상대를 Near만큼 앞까지 끌어오고, 다 끌려온 뒤 Stun초 동안 멈추게 합니다
				Kind = "Hook", Name = "갈고리 던지기", Cooldown = 11,
				Damage = 12, Speed = 110, Range = 48, Radius = 1.3, Windup = 0.18, PullSpeed = 80, Near = 5, Stun = 0.45,
			},
		},
	},
}

-- 공개될 때까지 남은 초. 이미 열렸으면 0
function Config.opensIn(class: string): number
	local at = Config.Classes[class].OpensAt
	if not at or RunService:IsStudio() then
		return 0
	end
	return math.max(0, at - Workspace:GetServerTimeNow())
end

function Config.isSoon(class: string): boolean
	return Config.opensIn(class) > 0
end

-- 지금 대결과 모험에서 고를 수 있는 직업들
function Config.openClasses(): { string }
	local list = {}
	for _, id in Config.Order do
		if not Config.isSoon(id) then
			table.insert(list, id)
		end
	end
	return list
end

Config.ArrowGravity = 18
Config.ArrowLife = 2.5
Config.ArrowRadius = 0.5

-- 봇 난이도. 연습에서는 직접 고르고, 대결의 빈자리를 채우는 봇은 Config.FillBot을 씁니다
Config.BotOrder = { "Easy", "Normal", "Hard" }
Config.FillBot = "Normal"
Config.Bots = {
	-- AimError: 조준이 빗나가는 각도, Lead: 움직임을 미리 읽는 정도, Reaction: 나를 보고 공격하기까지 걸리는 시간
	-- Rest: 공격한 뒤 쉬는 시간, Skill: 기술을 쓸 확률, Guard: 방패를 들 확률, Dodge: 옆으로 피하는 정도, Keep: 거리를 벌리는 정도
	Easy = {
		Name = "초급 AI", Desc = "천천히 움직이고 자주 빗나가요",
		AimError = 9, Lead = 0.2, Reaction = 1, Rest = { 1.2, 2.2 }, Skill = 0.15, Guard = 0.1, Dodge = 0.2, Keep = 0.5, Speed = 0.72, Damage = 0.55,
	},
	Normal = {
		Name = "중급 AI", Desc = "기술을 가끔 쓰고 조금 쉬어 가며 싸워요",
		AimError = 5, Lead = 0.6, Reaction = 0.5, Rest = { 0.35, 0.9 }, Skill = 0.5, Guard = 0.35, Dodge = 0.6, Keep = 0.8, Speed = 0.88, Damage = 0.8,
	},
	Hard = {
		Name = "고급 AI", Desc = "쉬지 않고 정확하게 공격해요",
		AimError = 2.6, Lead = 0.9, Reaction = 0.15, Rest = { 0, 0 }, Skill = 1, Guard = 0.55, Dodge = 1, Keep = 1, Speed = 1, Damage = 1,
	},
}

-- 맵. 모양은 tools/make_map.py와 tools/themes.py에서 만들고, 여기서는 이름과 하늘빛을 정합니다
Config.MapOrder = { "Castle", "Parking", "Desert", "Snow", "Playground" }
Config.Maps = {
	-- 과녁 연습에만 쓰는 곳이라 위의 MapOrder에는 넣지 않습니다
	Range = { Name = "과녁 연습장", Color = Color3.fromRGB(60, 170, 200) },
	Village = {
		Name = "달빛 마을", Color = Color3.fromRGB(90, 130, 90),
		Light = { ClockTime = 15.2, Brightness = 2.7, Ambient = Color3.fromRGB(168, 166, 172), OutdoorAmbient = Color3.fromRGB(165, 165, 172) },
		Air = { Density = 0.2, Haze = 0.6, Color = Color3.fromRGB(215, 225, 240) },
	},
	Castle = { Name = "왕의 성", Color = Color3.fromRGB(112, 106, 118) },
	Snow = {
		Name = "눈보라 설산", Color = Color3.fromRGB(96, 146, 190), Snowing = true,
		Light = { ClockTime = 13.5, Brightness = 2.3, Ambient = Color3.fromRGB(162, 168, 185), OutdoorAmbient = Color3.fromRGB(160, 168, 188) },
		Air = { Density = 0.22, Haze = 0.7, Color = Color3.fromRGB(205, 220, 240) },
	},
	Parking = {
		Name = "주차타워", Color = Color3.fromRGB(70, 90, 130),
		Lift = { Half = 4, Top = 40, Speed = 24 }, -- 가운데 바람 승강기
		Light = { ClockTime = 14, Brightness = 2.9, Ambient = Color3.fromRGB(178, 178, 188), OutdoorAmbient = Color3.fromRGB(165, 165, 178) },
		Air = { Density = 0.15, Haze = 0.4, Color = Color3.fromRGB(205, 220, 240) },
	},
	Playground = {
		Name = "물놀이 놀이터", Color = Color3.fromRGB(225, 115, 60),
		Light = { ClockTime = 13, Brightness = 2.9, Ambient = Color3.fromRGB(172, 168, 172), OutdoorAmbient = Color3.fromRGB(165, 165, 172) },
	},
	Desert = {
		Name = "오아시스 협곡", Color = Color3.fromRGB(190, 145, 70),
		Light = { ClockTime = 14.2, Brightness = 2.9, Ambient = Color3.fromRGB(178, 163, 148), OutdoorAmbient = Color3.fromRGB(172, 160, 146) },
		Air = { Density = 0.17, Haze = 0.7, Color = Color3.fromRGB(240, 210, 165) },
	},
}

return Config
