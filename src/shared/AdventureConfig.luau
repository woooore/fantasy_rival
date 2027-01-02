-- 솔로 모험 설정: 성장, 몬스터와 산적과 보스, 마을 사람, 직업별 이야기 퀘스트와 전직
local AdventureConfig = {}

-- 지금은 1장까지만 있습니다. 다음 이야기를 더하려면:
--   1) Classes의 직업마다 Quests 맨 뒤(그림자 왕 다음)에 퀘스트를 더합니다. 1장을 끝낸 사람도 거기서부터 저절로 이어집니다
--   2) MaxLevel을 올립니다. 경험치는 최고 레벨에서 멈춰 있어서 모두 그 레벨부터 이어서 오릅니다
AdventureConfig.MaxLevel = 10
AdventureConfig.ExpPerLevel = 8
AdventureConfig.MaxExp = (AdventureConfig.MaxLevel - 1) * AdventureConfig.ExpPerLevel
AdventureConfig.QuestExp = 5 -- 퀘스트를 하나 끝낼 때마다
AdventureConfig.ReviveGems = 15
AdventureConfig.ReviveGold = 150
AdventureConfig.InstantAwakeGems = 120 -- 전직하지 않고 모험 기술을 바로 여는 값

---------------------------------------------------------------- 마을 사람 (자리는 tools/village.py)
AdventureConfig.Npcs = {
	Elder = { Name = "촌장 하늘", Role = "마을 촌장", Class = "Mage", Look = { Hat = "Hat_Wizard" }, Color = Color3.fromRGB(120, 105, 160),
		Idle = { "달빛 마을에 온 걸 환영하네. 밤마다 숲이 술렁여서 걱정이야." } },
	Warrior = { Name = "바르칸", Role = "전사 스승", Class = "Warrior", Look = { Hat = "Hat_Knight", Armor = "Armor_Knight" }, Color = Color3.fromRGB(150, 60, 50),
		Idle = { "검은 거짓말을 하지 않는다. 흘린 땀만큼만 강해지지." } },
	Archer = { Name = "실비아", Role = "궁수 스승", Class = "Archer", Look = { Weapon = "Archer_Leaf" }, Color = Color3.fromRGB(70, 130, 75),
		Idle = { "쉿, 바람 소리를 들어 봐. 영새들이 울고 있어." } },
	Rogue = { Name = "까마귀", Role = "도적 스승", Class = "Rogue", Look = {}, Color = Color3.fromRGB(70, 55, 90),
		Idle = { "날 어떻게 찾았지? 제법인데." } },
	Mage = { Name = "오르벤", Role = "마법사 스승", Class = "Mage", Look = { Hat = "Hat_Wizard", Armor = "Armor_Robe" }, Color = Color3.fromRGB(60, 80, 160),
		Idle = { "만지지 마! 그 병은 아직 끓는 중이야." } },
	Pirate = { Name = "선장 마루", Role = "해적 스승", Class = "Pirate", Look = { Armor = "Armor_Captain" }, Color = Color3.fromRGB(150, 45, 45),
		Idle = { "바다는 거짓말쟁이야. 잔잔할 때가 제일 무섭거든, 하하!" } },
	Smith = { Name = "무쇠", Role = "대장장이", Color = Color3.fromRGB(110, 75, 50), Idle = { "쇠는 뜨거울 때 두드려야 해. 사람도 마찬가지고!" } },
	Healer = { Name = "솔잎", Role = "약초꾼", Color = Color3.fromRGB(110, 170, 120), Heals = true, Idle = { "상처를 치료해 줄게. 자, 이제 괜찮을 거야." } },
	Fisher = { Name = "물결", Role = "낚시꾼", Color = Color3.fromRGB(70, 130, 180), Idle = { "은빛 호수에는 물고기가 많아. 물속으로 들어가면 금방 찾을 거야." } },
}

---------------------------------------------------------------- 몬스터. 사람 모양이 아닌 것 (모양과 움직임은 server/Creatures.luau)
-- Sight: 이만큼 다가가면 덤빔 (없으면 도망만 다님), Reach: 공격이 닿는 거리, Rest: 공격 사이 시간
AdventureConfig.Creatures = {
	Fish = { Name = "은빛 물고기", Place = "Lake", Health = 14, Speed = 9, Exp = 1, Move = "Swim" },
	Bird = { Name = "영새", Place = "Cliff", Health = 12, Speed = 12, Exp = 1, Move = "Fly", Height = 11 },
	Slime = { Name = "말랑 슬라임", Place = "Meadow", Health = 30, Speed = 8, Exp = 1, Damage = 5, Sight = 13, Reach = 5, Rest = 1.8, Attack = "몸통 박치기" },
	Boar = { Name = "멧돼지", Place = "Forest", Health = 46, Speed = 14.5, Exp = 1, Damage = 8, Sight = 20, Reach = 6, Rest = 1.9, Attack = "들이받기" },
	Wolf = { Name = "회색 늑대", Place = "Forest", Health = 40, Speed = 15.5, Exp = 1, Damage = 7, Sight = 28, Reach = 5.5, Rest = 1.5, Attack = "물기" },
	Turtle = { Name = "바위거북", Place = "Rocks", Health = 80, Speed = 6.5, Exp = 2, Damage = 11, Sight = 13, Reach = 6.5, Rest = 2.4, Attack = "깨물기" },
}

-- 사람 모양 적. 필요한 퀘스트를 할 때만 나옵니다
AdventureConfig.Foes = {
	Bandit = { Name = "산적", Place = "Camp", Classes = { "Warrior", "Rogue", "Archer" }, Health = 0.55, Level = "Easy", Exp = 2 },
	Skeleton = { Name = "해골 병사", Color = Color3.fromRGB(226, 222, 206), Place = "Ruins", Classes = { "Warrior", "Archer" }, Health = 0.55, Level = "Easy", Exp = 2 },
	Ghost = { Name = "유령 해적", Color = Color3.fromRGB(150, 225, 210), Place = "Wreck", Classes = { "Pirate" }, Health = 0.55, Level = "Easy", Exp = 2 },
	Karon = { Name = "타락한 기사단장 카론", Place = "Ruins", Classes = { "Warrior" }, Health = 2.4, Level = "Normal", Exp = 10, Boss = true, Scale = 1.45,
		Look = { Hat = "Hat_Horns", Armor = "Armor_Dragon", Weapon = "Warrior_Inferno", Shield = "Shield_Dragon", Aura = "Aura_Fire" } },
	Griff = { Name = "영새 사냥꾼 그리프", Place = "Camp", Classes = { "Archer" }, Health = 3, Level = "Normal", Exp = 10, Boss = true, Scale = 1.4,
		Look = { Hat = "Hat_Crown", Armor = "Armor_Knight", Weapon = "Archer_Phoenix", Aura = "Aura_Fire" } },
	Jackal = { Name = "산적 두목 자칼", Place = "Camp", Classes = { "Rogue" }, Health = 3.3, Level = "Normal", Exp = 10, Boss = true, Scale = 1.4,
		Look = { Hat = "Hat_Horns", Armor = "Armor_Dragon", Weapon = "Rogue_Raven", Aura = "Aura_Dark" } },
	Morgan = { Name = "금지된 마도사 모르간", Place = "Ruins", Classes = { "Mage" }, Health = 3.5, Level = "Normal", Exp = 10, Boss = true, Scale = 1.4,
		Look = { Hat = "Hat_Crown", Armor = "Armor_Celestial", Weapon = "Mage_Galaxy", Aura = "Aura_Galaxy" } },
	Morak = { Name = "유령 선장 모라크", Color = Color3.fromRGB(120, 205, 195), Place = "Wreck", Classes = { "Pirate" }, Health = 3.2, Level = "Normal", Exp = 10, Boss = true, Scale = 1.4,
		Look = { Hat = "Hat_Captain", Armor = "Armor_Captain", Weapon = "Pirate_Kraken", Aura = "Aura_Ocean" } },
	King = { Name = "그림자 왕", Place = "Ruins", Classes = { "Warrior" }, Health = 3.6, Level = "Normal", Exp = 16, Boss = true, Scale = 1.75, Damage = 1.2,
		Look = { Hat = "Hat_Crown", Armor = "Armor_Dragon", Weapon = "Warrior_Galaxy", Shield = "Shield_Dragon", Aura = "Aura_Dark" } },
}

---------------------------------------------------------------- 줍는 물건
AdventureConfig.Items = {
	Sword = { Name = "부러진 검 조각", Color = Color3.fromRGB(190, 200, 215), Size = Vector3.new(0.5, 2.6, 0.9) },
	Flag = { Name = "빼앗긴 깃발", Color = Color3.fromRGB(215, 65, 60), Size = Vector3.new(0.3, 3, 2.4) },
	Feather = { Name = "영새 깃털", Color = Color3.fromRGB(150, 235, 255), Size = Vector3.new(0.4, 2, 0.9) },
	Cage = { Name = "갇힌 영새", Color = Color3.fromRGB(130, 220, 255), Size = Vector3.new(2, 2.4, 2) },
	Pouch = { Name = "동전 주머니", Color = Color3.fromRGB(235, 190, 80), Size = Vector3.new(1.4, 1.4, 1.4) },
	Letter = { Name = "비밀 편지", Color = Color3.fromRGB(245, 235, 205), Size = Vector3.new(1.8, 0.3, 1.2) },
	Chest = { Name = "떠오른 상자", Color = Color3.fromRGB(150, 95, 50), Size = Vector3.new(2.8, 1.8, 2) },
	Map = { Name = "보물 지도 조각", Color = Color3.fromRGB(240, 205, 130), Size = Vector3.new(1.8, 2.2, 0.3) },
	Coin = { Name = "저주받은 금화", Color = Color3.fromRGB(255, 205, 70), Size = Vector3.new(0.4, 1.6, 1.6) },
	Herb = { Name = "달빛 약초", Color = Color3.fromRGB(120, 235, 160), Size = Vector3.new(0.8, 2, 0.8) },
	Crystal = { Name = "마력 수정", Color = Color3.fromRGB(170, 120, 255), Size = Vector3.new(1.2, 3, 1.2) },
}

---------------------------------------------------------------- 이야기
-- Npc: 퀘스트를 주는 사람, Back: 끝나고 찾아갈 사람 (없으면 Npc), Say: 맡길 때, Done: 끝냈을 때 하는 말
-- Goals (위에서부터 차례로 할 필요는 없지만, Talk는 앞의 것을 다 해야 됩니다)
--   Kill: Of를 쓰러뜨리기 (With: 마지막 공격으로 써야 하는 기술)   Pick: At에서 Of 줍기
--   Event: Block(방패로 막기) / Head(머리 맞히기) / Back(등 뒤 맞히기)   Talk: Of에게 말 걸기
-- Guard: 함께 나오는 적, Job: 끝내면 되는 전직 단계, Final: 한 장의 끝
local FIREBALL = { "화염구", "화염구 폭발" }

local function final(say: { string }, done: { string })
	table.insert(done, "그런데 그림자가 아주 사라진 것 같지는 않네. 때가 되면 자네를 다시 부르겠네.")
	return {
		Title = "그림자 왕", Npc = "Elder", Gold = 300, Final = true, Say = say, Done = done,
		Goals = { { Kind = "Kill", Of = "King", Need = 1, Text = "그림자 왕 물리치기" } },
	}
end

AdventureConfig.Classes = {
	Warrior = {
		Story = "마을을 지키던 기사단은 하루아침에 무너졌다. 늙은 기사 바르칸은 그날의 이야기를 아무에게도 하지 않는다.",
		Jobs = { "기사", "성기사" },
		Move = { Name = "영웅의 도약", Cooldown = 6, Damage = 28, Stun = 0.8,
			Duel = { Cooldown = 14, Damage = 10, Stun = 0.3 },
			Desc = "높이 뛰어올라 내려찍어요. 주변 적에게 28 피해와 기절을 줘요." },
		Awake = { Name = "검기 폭발", Heal = 18, Wave = 22, Duel = { Heal = 9, Wave = 8 },
			Desc = "세 번째 베기마다 검기가 날아가고, 적을 쓰러뜨리면 체력을 18 회복해요." },
		Quests = {
			{ Title = "빈속으로는 칼도 못 든다", Npc = "Warrior", Back = "Fisher", Gold = 40,
				Say = { "검을 배우고 싶다고? 팔이 그렇게 가늘어서야 칼도 못 들겠군.", "서쪽 은빛 호수로 가서 물고기 5마리를 잡아라. 물속에서 휘두르는 칼이 진짜 힘을 길러 준다.", "잡은 물고기는 낚시꾼 물결에게 갖다줘라. 신세 진 게 좀 있어서 말이지." },
				Done = { "우와, 칼로 물고기를 잡아 오는 사람은 처음 봐!", "바르칸이 시켰지? 그 사람, 예전엔 왕성 기사단에서 제일 강했어. 지금은 그 얘기를 싫어하지만." },
				Goals = { { Kind = "Kill", Of = "Fish", Need = 5, Text = "은빛 물고기 잡기" } } },
			{ Title = "겁먹은 멧돼지", Npc = "Warrior", Gold = 50,
				Say = { "물고기는 먹을 만하더군. 이제 제대로 된 상대다.", "숲의 멧돼지들이 밭으로 뛰어들고 있다. 원래 순한 녀석들인데, 뭔가에 쫓기는 것처럼 말이야.", "5마리만 막아라. 정면으로 맞서는 법을 배우게 될 거다." },
				Done = { "녀석들 몸에 검은 자국이 있었다고?", "…그럴 리가 없어. 그날 분명히 끝났을 텐데." },
				Goals = { { Kind = "Kill", Of = "Boar", Need = 5, Text = "멧돼지 쓰러뜨리기" } } },
			{ Title = "막는 것이 먼저다", Npc = "Warrior", Gold = 60,
				Say = { "공격만 하는 전사는 오래 못 간다. 내 제자 카론도 그걸 끝까지 몰랐지.", "아무 몬스터나 좋다. 방패를 들고 공격을 5번 막아 내라. 막은 다음에 베는 거다." },
				Done = { "좋은 방패다. 네 뒤에 있는 사람은 안전하겠어.", "이제 너에게 보여 줄 것이 있다." },
				Goals = { { Kind = "Event", Of = "Block", Need = 5, Text = "방패로 공격 막기", At = "Forest" } } },
			{ Title = "흩어진 기사의 검", Npc = "Warrior", Gold = 120, Job = 1, Guard = "Skeleton",
				Say = { "남동쪽 무너진 왕성에 내 검이 있다. 기사단이 무너지던 날 세 조각으로 부러졌지.", "조각을 모두 찾아 대장장이 무쇠에게 가져가라. 그 검을 다시 세우는 사람이 다음 기사다.", "조심해라. 쓰러진 기사들이 해골이 되어 아직도 성을 지키고 있다." },
				Done = { "이 무게… 틀림없는 기사단의 검이다.", "무릎을 꿇어라. 오늘부터 너는 기사다. 이 마을의 방패가 되어라!" },
				Goals = {
					{ Kind = "Pick", Of = "Sword", At = "Ruins", Need = 3, Text = "부러진 검 조각 찾기" },
					{ Kind = "Talk", Of = "Smith", Need = 1, Text = "대장장이 무쇠에게 맡기기", Say = { "이건 바르칸의 검이잖아! 다시 볼 줄은 몰랐네.", "불을 최대로 올려야겠어. 땅! 땅! 땅! …좋아, 새것보다 낫지. 바르칸에게 보여 줘." } },
				} },
			{ Title = "갑옷이 될 등껍질", Npc = "Smith", Gold = 80,
				Say = { "기사가 됐는데 갑옷이 그게 뭐야. 내가 하나 만들어 줄게!", "동쪽 바위 언덕의 바위거북 등껍질이 필요해. 칼로는 흠집만 나니까 대지 강타(E)로 마무리해 줘. 3마리면 돼." },
				Done = { "이 정도면 용이 밟아도 멀쩡하겠는데!", "그런데 요즘 산적들이 왕성 물건을 사 모은대. 바르칸에게 알려 줘." },
				Goals = { { Kind = "Kill", Of = "Turtle", Need = 3, With = { "대지 강타" }, Text = "대지 강타로 바위거북 마무리하기" } } },
			{ Title = "빼앗긴 깃발", Npc = "Warrior", Gold = 90, Guard = "Bandit",
				Say = { "산적들이 기사단의 깃발을 갖고 있다고? 그건 우리가 마지막까지 지킨 것이다.", "남서쪽 산적 소굴에서 산적 5명을 쓰러뜨리고 깃발을 되찾아 와라." },
				Done = { "산적들에게 깃발을 가져오라고 시킨 자가 검은 갑옷을 입었다고?", "…카론. 살아 있었구나." },
				Goals = { { Kind = "Kill", Of = "Bandit", Need = 5, Text = "산적 쓰러뜨리기" }, { Kind = "Pick", Of = "Flag", At = "Camp", Need = 1, Text = "기사단 깃발 되찾기" } } },
			{ Title = "옛 제자", Npc = "Warrior", Gold = 200, Job = 2,
				Say = { "이제 말해 주마. 카론은 내가 가장 아끼던 제자였다. 더 강해지려고 그림자와 약속했고, 그날 밤 기사단을 배신했지.", "나는 차마 끝까지 베지 못했다. 그래서 숲도, 짐승들도 병든 거다.", "무너진 왕성으로 가라. 카론을 이제 그만 쉬게 해 다오." },
				Done = { "마지막에 '고맙다'고 했다고…? 그랬군.", "너는 내가 못 한 일을 해냈다. 너를 성기사로 부르겠다. 더 가르칠 것이 없구나." },
				Goals = { { Kind = "Kill", Of = "Karon", Need = 1, Text = "타락한 기사단장 카론 물리치기" } } },
			final({ "성기사여, 카론에게 힘을 준 것이 누구인지 알아냈네.", "그림자 왕. 왕성이 무너진 진짜 이유지. 카론이 쓰러지자 직접 모습을 드러냈어.", "바르칸도, 나도, 마을 사람 모두가 자네를 믿네. 다녀오게!" },
				{ "분수의 달빛석이 다시 빛나네! 그림자가 물러갔어!", "기사단은 사라지지 않았네. 자네가 바로 기사단일세." }),
		},
	},
	Archer = {
		Story = "영새가 노래하면 화살은 빗나가지 않는다고 한다. 그런데 요즘 절벽에서 영새의 노래가 들리지 않는다.",
		Jobs = { "명사수", "바람의 사수" },
		Move = { Name = "질풍 도약", Cooldown = 4.5, Haste = 2.5,
			Duel = { Cooldown = 12, Haste = 1.5 },
			Desc = "움직이는 쪽으로 공중을 뛰고, 2.5초 동안 빨라져요." },
		Awake = { Name = "삼연사", Heal = 12, Side = 0.65, Duel = { Heal = 6, Side = 0.35 },
			Desc = "활을 쏘면 양옆으로 화살이 두 발 더 나가고, 적을 쓰러뜨리면 체력을 12 회복해요." },
		Quests = {
			{ Title = "움직이는 과녁", Npc = "Archer", Gold = 40,
				Say = { "활을 잡아 봤구나? 그런데 과녁은 안 움직이잖아. 진짜는 달라.", "남쪽 말랑 들판에 슬라임이 통통 튀어 다녀. 활쏘기로 5마리를 맞혀서 쓰러뜨려 봐." },
				Done = { "나쁘지 않아! 끝까지 당겨서 쏘면 더 멀리, 더 세게 날아가.", "슬라임이 검게 변해 있었다고? 이상하네…" },
				Goals = { { Kind = "Kill", Of = "Slime", Need = 5, With = { "활쏘기" }, Text = "활쏘기로 슬라임 쓰러뜨리기" } } },
			{ Title = "숨을 멈추고", Npc = "Archer", Gold = 50,
				Say = { "좋은 궁수는 많이 쏘지 않아. 숨을 멈추고 딱 한 곳만 보지.", "어떤 상대든 좋으니 머리를 5번 맞혀 봐. 숲의 멧돼지는 머리가 커서 연습하기 좋아." },
				Done = { "이제 네 화살에 망설임이 없네.", "사실 부탁이 있어. 절벽의 영새들이 노래를 멈췄거든." },
				Goals = { { Kind = "Event", Of = "Head", Need = 5, Text = "머리 맞히기", At = "Forest" } } },
			{ Title = "둥지에 남은 깃털", Npc = "Archer", Gold = 60,
				Say = { "북동쪽 영새 절벽 꼭대기에 돌기둥이 있어. 그 위가 영새 둥지야.", "슈퍼 점프(Q)로 올라가서 깃털 3개만 주워 와 줘. 깃털 빛깔을 보면 무슨 일인지 알 수 있어." },
				Done = { "깃털 끝이 까맣게 탔어… 그림자에 물든 거야.", "더 늦기 전에 구해야 해." },
				Goals = { { Kind = "Pick", Of = "Feather", At = "Cliff", Need = 3, Text = "돌기둥 위 영새 깃털 줍기" } } },
			{ Title = "노래를 되찾아 줘", Npc = "Archer", Back = "Archer", Gold = 120, Job = 1,
				Say = { "그림자에 물든 영새는 화살로 그림자만 떨어뜨려 줘야 해. 다치게 하는 게 아니야, 깨워 주는 거야.", "빠르게 날아다니니까 조금 앞을 보고 쏴. 4마리를 부탁해." },
				Done = { "들려? 노래가 다시 시작됐어!", "영새가 인정한 궁수는 정말 오랜만이야. 오늘부터 너는 명사수야. 바람이 네 발을 밀어 줄 거야." },
				Goals = { { Kind = "Kill", Of = "Bird", Need = 4, Text = "그림자에 물든 영새 맞히기" } } },
			{ Title = "숲을 떠도는 늑대", Npc = "Healer", Gold = 80,
				Say = { "명사수님! 숲에 약초를 캐러 갔다가 늑대 떼에게 쫓겨 왔어요.", "늑대 6마리만 쫓아 주시면 안 될까요? 아, 그리고 숲에 이상한 덫이 잔뜩 있었어요." },
				Done = { "덕분에 살았어요! 이게 숲에 있던 덫이에요.", "영새를 산 채로 잡는 덫이라니… 실비아 님이 보셔야 해요." },
				Goals = { { Kind = "Kill", Of = "Wolf", Need = 6, Text = "회색 늑대 쓰러뜨리기" } } },
			{ Title = "새장을 열어라", Npc = "Archer", Gold = 90, Guard = "Bandit",
				Say = { "이 덫, 알아. 그리프가 쓰던 거야. 나와 함께 활을 배운 친구였어.", "남서쪽 산적 소굴에 영새들이 갇혀 있을 거야. 산적 5명을 쓰러뜨리고 새장 3개를 열어 줘." },
				Done = { "모두 무사히 날아갔어. 고마워.", "그리프가 영새의 힘을 뽑아 그림자에게 팔고 있었구나." },
				Goals = { { Kind = "Kill", Of = "Bandit", Need = 5, Text = "산적 쓰러뜨리기" }, { Kind = "Pick", Of = "Cage", At = "Camp", Need = 3, Text = "갇힌 영새 풀어 주기" } } },
			{ Title = "두 개의 활", Npc = "Archer", Gold = 200, Job = 2,
				Say = { "그리프는 나보다 활을 잘 쐈어. 그런데 사람들은 영새가 고른 나만 칭찬했지.", "그 마음을 알면서도 모른 척했어. 내 잘못도 있어.", "산적 소굴로 가 줘. 그리프를 막을 수 있는 건 이제 너뿐이야." },
				Done = { "그리프가 활을 내려놓았구나. 이제 내가 찾아가서 이야기해 볼게.", "네 화살에는 바람이 깃들었어. 이제 너를 바람의 사수라고 부를게!" },
				Goals = { { Kind = "Kill", Of = "Griff", Need = 1, Text = "영새 사냥꾼 그리프 물리치기" } } },
			final({ "바람의 사수여, 영새들이 한곳을 피해 날고 있네. 무너진 왕성이야.", "그리프에게서 영새의 힘을 사들인 자, 그림자 왕이 깨어났네.", "가장 높은 곳에서 가장 멀리 보는 자네라면 해낼 수 있을 걸세." },
				{ "들리나? 온 마을에 영새의 노래가 울려 퍼지네!", "이 노래는 앞으로 자네의 이야기가 될 걸세." }),
		},
	},
	Rogue = {
		Story = "까마귀는 원래 산적이었다. 어느 날 밤 혼자 소굴을 빠져나왔고, 그 이유를 아는 사람은 아무도 없다.",
		Jobs = { "암살자", "그림자 군주" },
		Move = { Name = "그림자 밟기", Cooldown = 5, Range = 48,
			Duel = { Cooldown = 14, Range = 28 },
			Desc = "가까운 적의 등 뒤로 순간이동하고, 단검과 표창을 바로 다시 던질 수 있어요." },
		Awake = { Name = "연쇄 칼날", Heal = 12, Chain = 7, Duel = { Heal = 6, Chain = 4 },
			Desc = "맞은 적 옆의 적에게도 칼날이 튀고, 적을 쓰러뜨리면 체력을 12 회복해요." },
		Quests = {
			{ Title = "주인 찾아 주기", Npc = "Rogue", Gold = 40,
				Say = { "도적이 되고 싶다고? 그럼 훔치는 것부터… 라고 할 줄 알았지?", "난 이제 돌려주는 쪽이야. 산적들이 도망치다 남쪽 말랑 들판에 동전 주머니를 흘렸어.", "5개 전부 주워 와. 슬라임이 삼키기 전에 빨리!" },
				Done = { "하나도 안 빼돌렸네? 합격.", "손이 빠른 것보다 손이 깨끗한 게 더 어려운 법이거든." },
				Goals = { { Kind = "Pick", Of = "Pouch", At = "Meadow", Need = 5, Text = "동전 주머니 줍기" } } },
			{ Title = "날아다니는 영새", Npc = "Rogue", Gold = 50,
				Say = { "이번엔 표창이야. 단검은 떨어지지만 표창은 곧게 날아가지.", "북동쪽 영새 절벽에 그림자에 물든 영새들이 날아다녀. 표창(오른쪽 클릭)으로 4마리를 맞혀서 그림자를 떨어뜨려.", "날아갈 자리를 먼저 보고 던져. 지금 있는 자리에 던지면 늦어." },
				Done = { "이야, 하늘을 나는 걸 맞히다니.", "그런데 영새에 왜 그림자가 붙었을까. 나쁜 예감이 드는데." },
				Goals = { { Kind = "Kill", Of = "Bird", Need = 4, With = { "표창" }, Text = "표창으로 영새 맞히기" } } },
			{ Title = "등 뒤의 한 수", Npc = "Rogue", Gold = 60,
				Say = { "정면으로 싸우면 우리는 져. 전사도 아닌데 왜 정면으로 가?", "단검을 등 뒤에 4번 맞혀 봐. 느릿느릿한 바위거북이 딱 좋아. 그림자 질주(Q)로 돌아가면 쉬워." },
				Done = { "이제 발소리도 안 나네.", "좋아, 진짜 일을 맡길 때가 됐어." },
				Goals = { { Kind = "Event", Of = "Back", Need = 4, Text = "등 뒤에 단검 맞히기", At = "Rocks" } } },
			{ Title = "절벽 위의 편지", Npc = "Rogue", Gold = 120, Job = 1,
				Say = { "산적들은 영새 절벽 돌기둥 위에 비밀 편지를 숨겨. 아무나 못 올라가니까.", "그림자 질주(Q)를 켜고 벽 쪽으로 달리면 올라갈 수 있어. 편지를 찾으면 촌장님께 먼저 보여 드려." },
				Done = { "촌장님이 네 얘기를 했어. 믿을 만한 사람이라고.", "나도 그 말을 듣는 데 10년이 걸렸는데. 오늘부터 너는 암살자야. 어둠 속에서 마을을 지키는 사람이지." },
				Goals = {
					{ Kind = "Pick", Of = "Letter", At = "Cliff", Need = 1, Text = "돌기둥 위 비밀 편지 찾기" },
					{ Kind = "Talk", Of = "Elder", Need = 1, Text = "촌장 하늘에게 편지 보여 주기", Say = { "어디 보자… '보름달이 뜨면 달빛석을 훔친다. 자칼.' 이럴 수가!", "자네가 아니었으면 큰일 날 뻔했네. 까마귀에게도 고맙다고 전해 주게." } },
				} },
			{ Title = "호수에 버린 과거", Npc = "Rogue", Gold = 80,
				Say = { "자칼은 산적 두목이야. 나한테 형제 같은 사람이었지.", "내가 소굴을 나올 때 훔친 상자들을 은빛 호수에 던져 버렸거든. 그게 요즘 떠오르고 있대.", "상자 3개를 건져 와. 안에 소굴 지도가 있을 거야." },
				Done = { "그대로네. 이 지도도, 그날 밤의 내 겁쟁이 같은 글씨도.", "자칼은 마을에 불을 지르자고 했어. 그래서 도망쳤지. 막지 않고, 도망만 쳤어." },
				Goals = { { Kind = "Pick", Of = "Chest", At = "Lake", Need = 3, Text = "호수에 떠오른 상자 건지기" } } },
			{ Title = "옛 동료들", Npc = "Rogue", Gold = 90, Guard = "Bandit",
				Say = { "이번엔 도망치지 않을 거야. 도와줘.", "남서쪽 산적 소굴에서 산적 6명을 쓰러뜨려. 자칼이 나타날 때까지 흔들어 놓는 거야." },
				Done = { "소굴이 발칵 뒤집혔다는데? 역시 내 제자야.", "자칼이 널 찾고 있대. 준비됐지?" },
				Goals = { { Kind = "Kill", Of = "Bandit", Need = 6, Text = "산적 쓰러뜨리기" } } },
			{ Title = "산적 두목 자칼", Npc = "Rogue", Gold = 200, Job = 2,
				Say = { "자칼은 빠르고 비겁해. 멀리 있다고 안심하지 마.", "이걸 전해 줘. '나는 이제 도망치지 않는다'고." },
				Done = { "끝났구나… 자칼이 웃으면서 '늦었잖아'라고 했다고?", "바보 같은 녀석. 고마워. 이제 어둠은 네 편이야. 그림자 군주라는 이름, 너한테 줄게." },
				Goals = { { Kind = "Kill", Of = "Jackal", Need = 1, Text = "산적 두목 자칼 물리치기" } } },
			final({ "그림자 군주라, 이름 한번 무섭구먼. 하지만 진짜 그림자가 따로 있네.", "자칼에게 달빛석을 훔치라고 시킨 자, 그림자 왕이 무너진 왕성에 나타났어.", "그림자를 이길 수 있는 건 그림자를 아는 자네뿐일세." },
				{ "달빛석이 무사하네. 마을도, 사람들도!", "까마귀가 광장에서 자네 자랑을 하고 있더군. 밝은 대낮에 말일세." }),
		},
	},
	Mage = {
		Story = "마법사의 탑에는 열리지 않는 방이 하나 있다. 오르벤은 그 문 앞을 지날 때마다 걸음을 멈춘다.",
		Jobs = { "원소술사", "대마법사" },
		Move = { Name = "서리 점멸", Cooldown = 4.5, Distance = 26, Damage = 15, SlowMul = 0.5, SlowTime = 2.5,
			Duel = { Cooldown = 14, Distance = 18, Damage = 8, SlowMul = 0.6, SlowTime = 1.2 },
			Desc = "앞으로 순간이동하면서 주변 적을 얼려 느리게 만들어요." },
		Awake = { Name = "삼중 마법", Heal = 12, Side = 0.65, Wide = 1.4, Duel = { Heal = 6, Side = 0.35, Wide = 1.2 },
			Desc = "화염구 폭발이 커지고 얼음 덩어리가 세 갈래로 나가요. 적을 쓰러뜨리면 체력을 12 회복해요." },
		Quests = {
			{ Title = "폭발하지 않게", Npc = "Mage", Gold = 40,
				Say = { "어서 와! 마침 조수가 필요했어. 지난번 조수는… 아니, 아무것도 아니야.", "남쪽 말랑 들판의 슬라임을 화염구로 5마리 녹여 와. 불 조절 연습이야. 태우지 말고 녹여!" },
				Done = { "눈썹이 멀쩡하네? 재능이 있어!", "그런데 슬라임 안에 검은 알갱이가 있네. 이건 자연스러운 게 아니야." },
				Goals = { { Kind = "Kill", Of = "Slime", Need = 5, With = FIREBALL, Text = "화염구로 슬라임 쓰러뜨리기" } } },
			{ Title = "달빛 약초", Npc = "Mage", Back = "Healer", Gold = 50,
				Say = { "검은 알갱이를 없애는 약이 필요해. 약초꾼 솔잎이라면 만들 수 있어.", "북쪽 속삭이는 숲에서 달빛 약초 5개를 모아 솔잎에게 가져다줘. 늑대를 조심하고!" },
				Done = { "이렇게 싱싱한 달빛 약초는 오랜만이에요!", "오르벤 님은 예전에 제자를 잃은 뒤로 밤에도 탑의 불을 끄지 않으세요. 잘 부탁드려요." },
				Goals = { { Kind = "Pick", Of = "Herb", At = "Forest", Need = 5, Text = "달빛 약초 모으기" } } },
			{ Title = "얼음은 천천히", Npc = "Mage", Gold = 60,
				Say = { "불은 급하고 얼음은 느긋해. 마법사는 둘 다 다룰 줄 알아야 해.", "은빛 호수의 물고기 3마리를 얼음 덩어리(E)로 잡아 와. 화염구로는 안 돼, 생선 수프가 되어 버리니까!" },
				Done = { "꽁꽁 얼었네! 저녁거리도 생기고 일석이조야.", "너 정말 빨리 배우는구나. …모르간처럼." },
				Goals = { { Kind = "Kill", Of = "Fish", Need = 3, With = { "얼음 덩어리" }, Text = "얼음 덩어리로 물고기 잡기" } } },
			{ Title = "원소의 시험", Npc = "Mage", Gold = 120, Job = 1,
				Say = { "이제 시험이야. 동쪽 바위 언덕에서 마력 수정 3개를 캐 와.", "그리고 영새 절벽에서 그림자에 물든 영새 3마리를 마법으로 깨워 줘. 땅의 힘과 하늘의 힘, 둘 다 네 편이 되어야 해." },
				Done = { "수정이 네 손에서 노래하잖아! 이런 건 책에서만 봤어.", "합격! 오늘부터 너는 원소술사야. 이제 발밑의 땅도 널 멈추지 못해." },
				Goals = { { Kind = "Pick", Of = "Crystal", At = "Rocks", Need = 3, Text = "마력 수정 캐기" }, { Kind = "Kill", Of = "Bird", Need = 3, Text = "그림자에 물든 영새 깨우기" } } },
			{ Title = "단단한 껍질의 비밀", Npc = "Mage", Gold = 80,
				Say = { "바위거북의 등껍질은 마법을 튕겨 내. 그런데 요즘은 그림자까지 품고 있대.", "3마리만 조사해 줘. 마법으로 천천히, 안전하게 멀리서 말이야." },
				Done = { "등껍질에 글자가 새겨져 있어. 이건… 모르간의 글씨야.", "탑의 잠긴 방 주인. 내 제자였어." },
				Goals = { { Kind = "Kill", Of = "Turtle", Need = 3, Text = "바위거북 쓰러뜨리기" } } },
			{ Title = "깨어난 해골들", Npc = "Elder", Gold = 90, Guard = "Skeleton",
				Say = { "원소술사여, 무너진 왕성에서 해골들이 일어나고 있네. 누군가 금지된 마법을 쓰는 게야.", "해골 병사 6마리를 잠재워 주게. 그리고 오르벤에게는… 너무 캐묻지 말아 주게." },
				Done = { "수고했네. 해골을 깨운 마법의 흔적이 탑의 마법과 똑같더군.", "오르벤에게 가 보게. 이제는 말해 줄 때가 됐어." },
				Goals = { { Kind = "Kill", Of = "Skeleton", Need = 6, Text = "해골 병사 잠재우기" } } },
			{ Title = "잠긴 방의 제자", Npc = "Mage", Gold = 200, Job = 2,
				Say = { "모르간은 병든 가족을 살리려고 금지된 책을 펼쳤어. 나는 화만 냈지, 이유를 묻지 않았어.", "그날 문을 잠그고 나간 뒤로 돌아오지 않았어. 그림자가 그 틈을 파고든 거야.", "무너진 왕성으로 가서 모르간을 막아 줘. 그리고 방은 치우지 않고 그대로 뒀다고 전해 줘." },
				Done = { "모르간이 울었다고…? 그래. 오늘은 탑의 불을 끄고 잘 수 있겠어.", "너는 불과 얼음, 그리고 마음까지 다룰 줄 아는구나. 이제 네가 대마법사야." },
				Goals = { { Kind = "Kill", Of = "Morgan", Need = 1, Text = "금지된 마도사 모르간 물리치기" } } },
			final({ "대마법사여, 금지된 책을 쓴 자가 누구인지 밝혀졌네.", "그림자 왕. 책으로 사람들의 슬픔을 모아 힘을 키우고 있었지.", "무너진 왕성에서 기다리고 있어. 자네의 마법으로 그 책의 마지막 장을 닫아 주게." },
				{ "하늘이 맑아졌네! 책도 재가 되어 사라졌어.", "오르벤이 잠긴 방의 문을 활짝 열어 두었더군. 자네 덕분일세." }),
		},
	},
	Pirate = {
		Story = "선장 마루는 바다를 떠나 호숫가에서 산다. 안개 낀 밤이면 난파선 쪽에서 마루의 이름을 부르는 노래가 들려온다.",
		Jobs = { "갑판장", "전설의 선장" },
		Move = { Name = "포탄 세례", Cooldown = 7, Range = 60, Delay = 0.35, Damage = 30, Radius = 11,
			Duel = { Cooldown = 14, Range = 45, Delay = 0.55, Damage = 14, Radius = 8 },
			Desc = "조준한 곳에 하늘에서 포탄이 떨어져요. 주변 적에게 30 피해를 줘요." },
		Awake = { Name = "마지막 한 발", Heal = 12, Boom = 20, Wide = 9, Duel = { Heal = 6, Boom = 7, Wide = 6 },
			Desc = "여섯 번째 총알이 크게 터지고, 적을 쓰러뜨리면 체력을 12 회복해요." },
		Quests = {
			{ Title = "호수도 바다다", Npc = "Pirate", Gold = 40,
				Say = { "해적이 되고 싶다고? 하하, 배짱 한번 좋구나!", "바다가 없어도 해적은 할 수 있어. 호수에 내 상자 3개가 떠다니거든. 건져 와 봐.", "젖는 걸 무서워하면 해적이 아니지!" },
				Done = { "좋아, 쫄딱 젖었구나. 합격이다!", "상자가 왜 떠다니냐고? …그건 나중에 이야기해 주마." },
				Goals = { { Kind = "Pick", Of = "Chest", At = "Lake", Need = 3, Text = "호수에 떠오른 상자 건지기" } } },
			{ Title = "여섯 발의 규칙", Npc = "Pirate", Gold = 50,
				Say = { "리볼버는 딱 여섯 발이다. 다 쏘면 장전하는 동안 빈손이 되지.", "그러니 한 발 한 발 아껴 쏴야 해. 북동쪽 절벽에서 그림자에 물든 영새 4마리를 리볼버(왼쪽 클릭)로 맞혀 봐라." },
				Done = { "이야, 총알을 허투루 안 쓰는구나.", "마지막 한 발은 늘 가장 중요할 때를 위해 남겨 둬라." },
				Goals = { { Kind = "Kill", Of = "Bird", Need = 4, With = { "리볼버" }, Text = "리볼버로 영새 맞히기" } } },
			{ Title = "칼은 가까이서", Npc = "Pirate", Back = "Smith", Gold = 60,
				Say = { "총알이 떨어졌는데 적이 코앞이면? 그때는 해적칼이지.", "북쪽 숲 멧돼지 4마리를 해적칼(오른쪽 클릭)로 쓰러뜨려라. 끝나면 대장장이 무쇠에게 칼을 보여 줘." },
				Done = { "칼날이 하나도 안 나갔네! 제대로 벴다는 뜻이야.", "이 칼, 마루가 쓰던 거지? 배가 가라앉던 날에도 이걸 쥐고 있었다던데." },
				Goals = { { Kind = "Kill", Of = "Boar", Need = 4, With = { "해적칼" }, Text = "해적칼로 멧돼지 쓰러뜨리기" } } },
			{ Title = "하늘에 거는 밧줄", Npc = "Pirate", Gold = 120, Job = 1,
				Say = { "이제 시험이다. 영새 절벽 돌기둥 위에 내 보물 지도 조각 2개를 숨겨 뒀어.", "점프한 다음 돌기둥 꼭대기 쪽에 밧줄(Q)을 걸면 하늘로 솟아오를 거다. 지도를 찾으면 낚시꾼 물결에게 읽어 달라고 해." },
				Done = { "지도가 난파선을 가리킨다고? …역시 그랬군.", "오늘부터 너는 갑판장이다! 하늘에서 포탄을 부르는 신호를 가르쳐 주마." },
				Goals = {
					{ Kind = "Pick", Of = "Map", At = "Cliff", Need = 2, Text = "돌기둥 위 지도 조각 찾기" },
					{ Kind = "Talk", Of = "Fisher", Need = 1, Text = "낚시꾼 물결에게 지도 보여 주기", Say = { "어디 보자, 호수 남쪽 난파선 해변이네!", "거기는 밤마다 유령 해적들이 노래를 부르는 곳이야. 가까이 가지 않는 게 좋을 텐데…" } },
				} },
			{ Title = "유령들의 노래", Npc = "Pirate", Gold = 80, Guard = "Ghost",
				Say = { "그 난파선은 내 배였다. 이름은 '달빛 갈매기'였지.", "호수 남쪽 난파선 해변으로 가서 유령 해적 5명을 잠재워 다오. 모두… 내 선원들이었어." },
				Done = { "노래가 잦아들었구나. 고맙다.", "그 녀석들은 내가 돌아오기를 기다리고 있었던 거야." },
				Goals = { { Kind = "Kill", Of = "Ghost", Need = 5, Text = "유령 해적 잠재우기" } } },
			{ Title = "저주받은 금화", Npc = "Pirate", Gold = 90, Guard = "Ghost",
				Say = { "우리 배는 금화 때문에 가라앉았다. 만지면 욕심이 커지는 저주받은 금화였지.", "난파선 해변에 흩어진 금화 4개를 주워 와라. 주머니에 넣지 말고, 꼭 나한테 가져와!" },
				Done = { "하나, 둘, 셋, 넷. 다 가져왔구나. 너는 나보다 강하다.", "나는 그날 금화를 버리지 못했어. 그래서 배가 가라앉았지." },
				Goals = { { Kind = "Pick", Of = "Coin", At = "Wreck", Need = 4, Text = "저주받은 금화 줍기" } } },
			{ Title = "유령 선장 모라크", Npc = "Pirate", Gold = 200, Job = 2,
				Say = { "모라크는 내 부선장이자 가장 친한 친구였다. 끝까지 배를 지키다 금화에 사로잡혔어.", "나는 차마 못 가겠다. 네가 가서 그 친구를 쉬게 해 다오.", "그리고 전해 줘. '선장이 늦어서 미안하다'고." },
				Done = { "모라크가 모자를 벗고 웃었다고? …그 녀석다운 인사구나.", "이제 달빛 갈매기의 깃발은 네 것이다. 오늘부터 네가 전설의 선장이야!" },
				Goals = { { Kind = "Kill", Of = "Morak", Need = 1, Text = "유령 선장 모라크 물리치기" } } },
			final({ "전설의 선장이여, 금화에 저주를 건 자를 찾아냈네.", "그림자 왕이야. 사람들의 욕심을 모아 무너진 왕성에서 힘을 키우고 있었지.", "바다를 건너온 자네라면 그 어둠도 건널 수 있을 걸세. 닻을 올리게!" },
				{ "금화가 모두 평범한 조약돌로 변했다네! 저주가 풀린 게야.", "마루가 새 배를 만들기 시작했더군. 뱃머리에 자네 이름을 새기던데!" }),
		},
	},
}

-- 다음 이야기가 나올 때까지 촌장이 계속 주는 부탁
AdventureConfig.Errands = {
	{ Title = "오늘 저녁은 생선", Of = "Fish", Need = 6, Text = "은빛 물고기 잡기", Say = "오늘은 마을 잔치라네. 물고기를 조금 잡아다 주겠나?" },
	{ Title = "밭을 지켜라", Of = "Boar", Need = 6, Text = "멧돼지 쓰러뜨리기", Say = "멧돼지들이 또 밭을 파헤쳤네. 좀 쫓아 주게." },
	{ Title = "늑대 순찰", Of = "Wolf", Need = 6, Text = "회색 늑대 쓰러뜨리기", Say = "숲길이 위험하다는군. 늑대를 정리해 주게." },
	{ Title = "남은 산적들", Of = "Bandit", Need = 6, Text = "산적 쓰러뜨리기", Say = "흩어졌던 산적들이 다시 모이고 있네. 혼을 내 주게." },
	{ Title = "거북 언덕", Of = "Turtle", Need = 4, Text = "바위거북 쓰러뜨리기", Say = "바위거북이 길을 막고 있다네. 치워 줄 수 있겠나?" },
}
AdventureConfig.ErrandGold = 50

---------------------------------------------------------------- 계산
function AdventureConfig.levelOf(exp: number): number
	return math.clamp(1 + exp // AdventureConfig.ExpPerLevel, 1, AdventureConfig.MaxLevel)
end

-- step번째 퀘스트를 할 차례일 때의 전직 단계 (0, 1, 2)
function AdventureConfig.jobOf(class: string, step: number): number
	local job = 0
	for i, quest in AdventureConfig.Classes[class].Quests do
		if i < step and quest.Job then
			job = quest.Job
		end
	end
	return job
end

-- 저장된 기록(stats)으로 배운 기술이 있는지: 1차 기술(Move), 2차 기술(Awake). 모험과 대결, 화면이 모두 이것으로 확인합니다
-- move와 awake는 웨이브 방식일 때 연 기술, boughtAwake는 보석으로 산 기술입니다
function AdventureConfig.skills(class: string, stats: any): (boolean, boolean)
	if not AdventureConfig.Classes[class] then
		return false, false -- 아직 이야기가 없는 직업 (해적)
	end
	local job = AdventureConfig.jobOf(class, stats.step)
	return stats.boughtAwake == true or stats.move == true or job >= 1, stats.boughtAwake == true or stats.awake == true or job >= 2
end

-- 전직한 이름. 아직이면 nil
function AdventureConfig.title(class: string, step: number): string?
	return AdventureConfig.Classes[class].Jobs[AdventureConfig.jobOf(class, step)]
end

return AdventureConfig
