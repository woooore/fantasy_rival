-- 골드, 보석, 산 물건, 게임패스, 하루 1판 스킨 체험, 천장 뽑기, 모험 성장 저장
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AdventureConfig = require(ReplicatedStorage.Shared.AdventureConfig)
local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)

local Profile = {}
local rng = Random.new()
local profiles: { [Player]: any } = {}
Profile.changed = nil :: ((player: Player) -> ())? -- 장착이나 체험 스킨이 바뀌었을 때

local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("ClassArena_v1")
end)

local function key(player: Player): string
	return "player_" .. player.UserId
end

local function todayNumber(): number
	return os.time() // 86400
end

local function ensureAdventure(raw: any)
	local adv = if type(raw) == "table" then raw else {}
	local classes = if type(adv.classes) == "table" then adv.classes else {}
	local result = {}
	for _, class in Config.Order do
		local c = if type(classes[class]) == "table" then classes[class] else {}
		-- step이 없으면 웨이브 방식일 때의 기록입니다. 그때 연 기술과 레벨은 그대로 이어 줍니다
		local old = c.step == nil
		local have, savedHave = {}, if type(c.have) == "table" then c.have else {}
		for i, count in savedHave do
			have[i] = tonumber(count) or 0
		end
		result[class] = {
			exp = math.min(tonumber(if old then c.kills else c.exp) or 0, AdventureConfig.MaxExp),
			step = math.clamp(tonumber(c.step) or 1, 1, #AdventureConfig.Classes[class].Quests + 1),
			active = c.active == true,
			have = have,
			move = c.move == true or (old and (tonumber(c.special) or 0) >= (if class == "Mage" then 8 else 5)),
			awake = c.awake == true or (old and (tonumber(c.kills) or 0) >= 15),
			boughtAwake = c.boughtAwake == true,
		}
	end
	return { classes = result }
end

local function owns(profile, item): boolean
	return item.Gold == 0 or profile.passes[item.Id] == true or table.find(profile.data.owned, item.Id) ~= nil
end

local function grantOwned(profile, id: string)
	if not table.find(profile.data.owned, id) then
		table.insert(profile.data.owned, id)
	end
end

-- 가지고 있는 것만 골라낸 장착 상태
local function worn(profile): { [string]: string }
	local result = {}
	for slotKey, id in profile.data.equipped do
		local item = Items.ById[id]
		if item and Items.key(item) == slotKey and owns(profile, item) then
			result[slotKey] = id
		end
	end
	return result
end

local function publish(player: Player, profile)
	local list = table.clone(profile.data.owned)
	for id in profile.passes do
		if not table.find(list, id) then
			table.insert(list, id)
		end
	end
	player:SetAttribute("Gold", profile.data.gold)
	player:SetAttribute("Gems", profile.data.gems)
	player:SetAttribute("GiftDay", profile.data.giftDay)
	player:SetAttribute("DrawDay", profile.data.drawDay)
	player:SetAttribute("TrialDay", profile.data.trialDay)
	player:SetAttribute("TunaDay", profile.data.tunaDay)
	player:SetAttribute("TrialItem", profile.trialItem)
	player:SetAttribute("SpinDay", profile.data.spinDay)
	player:SetAttribute("Spins", profile.data.spins)
	player:SetAttribute("AwakeTrialDay", profile.data.awakeTrialDay)
	player:SetAttribute("AwakeTrialOn", profile.awakeTrial == true)
	player:SetAttribute("Pity", profile.data.pity)
	player:SetAttribute("StarterOwned", profile.data.starter == true)
	player:SetAttribute("Newbie", if profile.newbie then true else nil)
	player:SetAttribute("Owned", HttpService:JSONEncode(list))
	player:SetAttribute("Worn", HttpService:JSONEncode(worn(profile)))
	player:SetAttribute("Adventure", HttpService:JSONEncode(profile.data.adventure))
end

local function wear(profile, item)
	profile.data.equipped[Items.key(item)] = item.Id
end

local function grantStarter(profile)
	profile.data.starter = true
	profile.data.gems += Items.StarterPack.Gems
	profile.data.gold += Items.StarterPack.Gold
	for _, id in Items.StarterPack.Rewards do
		grantOwned(profile, id)
		local item = Items.ById[id]
		if item then
			wear(profile, item)
		end
	end
end

-- 로블록스 구매 기록에 있는지. 잠깐 오류가 나도 산 물건이 사라져 보이지 않게 몇 번 더 물어봅니다
local function ownsPass(player: Player, passId: number): boolean
	for attempt = 1, 3 do
		local ok, has = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
		end)
		if ok then
			return has
		end
		task.wait(attempt)
	end
	return false
end

-- 게임패스는 저장소가 아니라 로블록스 구매 기록으로 확인합니다
local function checkPasses(player: Player, profile)
	local found = false
	for _, item in Items.List do
		if item.Pass and item.Pass > 0 then
			if ownsPass(player, item.Pass) then
				profile.passes[item.Id] = true
				found = true
			end
		end
	end
	if Items.StarterPack.Pass > 0 and not profile.data.starter then
		if ownsPass(player, Items.StarterPack.Pass) and not profile.data.starter then
			grantStarter(profile)
			profile.dirty = true
			found = true
		end
	end
	if found and profiles[player] == profile then
		publish(player, profile)
		if Profile.changed then
			Profile.changed(player)
		end
	end
end

-- 오늘의 참치 체험이 남아 있는지
local function dailyLeft(profile, id: string?): boolean
	return id == Items.DailyTrial and profile.data.tunaDay < todayNumber()
end

-- 체험 한 번을 쓴 것으로 적습니다
local function spendTrial(profile, id: string)
	if dailyLeft(profile, id) then
		profile.data.tunaDay = todayNumber()
	else
		profile.data.trialDay = todayNumber()
	end
end

-- 오늘 처음 들어왔으면 참치를 들려 줍니다. 한 판 싸우기 전까지는 다시 들어와도 남아 있습니다
local function giveDailyTrial(player: Player, profile)
	local item = Items.ById[Items.DailyTrial]
	if not dailyLeft(profile, item.Id) or owns(profile, item) or (item.Pass > 0 and ownsPass(player, item.Pass)) then
		return
	end
	if profiles[player] == profile and not profile.trialItem then
		profile.trialItem = item.Id
		publish(player, profile)
		if Profile.changed then
			Profile.changed(player)
		end
	end
end

local function checkPolicy(player: Player, profile)
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	if ok then
		profile.limited = info.ArePaidRandomItemsRestricted ~= false
	else
		profile.limited = not RunService:IsStudio()
	end
	player:SetAttribute("DrawLimited", profile.limited)
end

function Profile.load(player: Player)
	local data = {
		gold = Config.Economy.StartGold,
		giftDay = 0,
		drawDay = 0,
		trialDay = 0,
		tunaDay = 0, -- 날마다 주는 참치 체험을 쓴 날
		spinDay = 0, -- 무료 돌림판을 돌린 날
		spins = 0, -- 남은 돌림판 이용권
		awakeTrialDay = 0,
		pity = 0,
		starter = false,
		met = false, -- 대전이나 모험을 한 번이라도 해 봤는지
		firstQuest = false, -- 첫 퀘스트 선물을 받았는지
		gems = 0,
		saveSeq = 0,
		owned = {},
		equipped = {},
		receipts = {},
		adventure = ensureAdventure(nil),
	}
	local canSave = false
	if store then
		for attempt = 1, 3 do
			local ok, saved = pcall(function()
				return (store :: DataStore):GetAsync(key(player))
			end)
			if ok then
				canSave = true
				if type(saved) == "table" then
					data.gold = tonumber(saved.gold) or data.gold
					data.giftDay = tonumber(saved.giftDay) or 0
					data.drawDay = tonumber(saved.drawDay) or 0
					data.trialDay = tonumber(saved.trialDay) or 0
					data.tunaDay = tonumber(saved.tunaDay) or 0
					data.spinDay = tonumber(saved.spinDay) or 0
					data.spins = tonumber(saved.spins) or 0
					data.awakeTrialDay = tonumber(saved.awakeTrialDay) or 0
					data.pity = tonumber(saved.pity) or 0
					data.starter = saved.starter == true
					data.gems = tonumber(saved.gems) or 0
					data.saveSeq = tonumber(saved.saveSeq) or 0
					data.receipts = if type(saved.receipts) == "table" then saved.receipts else {}
					data.owned = if type(saved.owned) == "table" then saved.owned else {}
					data.equipped = if type(saved.equipped) == "table" then saved.equipped else {}
					data.adventure = ensureAdventure(saved.adventure)
					data.met = saved.met ~= false -- 이 기록이 생기기 전부터 하던 사람은 처음이 아닙니다
					data.firstQuest = saved.firstQuest == true
					for _, stats in data.adventure.classes do
						data.firstQuest = data.firstQuest or stats.step > 1
					end
				end
				break
			elseif attempt < 3 then
				task.wait(1)
			end
		end
	end
	if player.Parent ~= Players then
		return
	end
	local profile = {
		data = data,
		passes = {},
		canSave = canSave,
		dirty = false,
		newbie = RunService:IsStudio() or (canSave and not data.met), -- 처음 온 사람 안내를 볼지. 스튜디오에서는 시험할 수 있게 늘 봅니다
		limited = true,
		trialItem = nil :: string?,
		trialWorn = false, -- 이번 판에서 체험 스킨을 실제로 들었는지
		awakeTrial = false,
		awakeWorn = false, -- 이번 모험에서 체험 각성을 실제로 썼는지
	}
	profiles[player] = profile
	player:SetAttribute("SaveOn", canSave)
	publish(player, profile)
	task.spawn(checkPasses, player, profile)
	task.spawn(giveDailyTrial, player, profile)
	task.spawn(checkPolicy, player, profile)
end

function Profile.save(player: Player): boolean
	local profile = profiles[player]
	if not profile or not profile.canSave or not profile.dirty or not store then
		return false
	end
	profile.dirty = false
	profile.data.saveSeq = (profile.data.saveSeq or 0) + 1
	local snapshot = profile.data
	local written = false
	local ok, err = pcall(function()
		(store :: DataStore):UpdateAsync(key(player), function(old)
			if type(old) == "table" and (tonumber(old.saveSeq) or 0) > snapshot.saveSeq then
				written = false
				return nil -- 더 최신 서버 기록이 있으면 덮어쓰지 않습니다
			end
			written = true
			return snapshot
		end)
	end)
	if not ok or not written then
		profile.dirty = true
		warn("저장 실패:", player.Name, if ok then "더 최신 기록이 있음" else err)
		return false -- 보석 구매는 정말 저장됐을 때만 완료로 알립니다
	end
	return true
end

function Profile.release(player: Player)
	-- 체험 도중에 게임을 꺼도 오늘 체험은 쓴 것으로 칩니다
	local profile = profiles[player]
	if profile and profile.trialWorn and profile.trialItem then
		spendTrial(profile, profile.trialItem)
		profile.dirty = true
	end
	if profile and profile.awakeWorn then
		profile.data.awakeTrialDay, profile.dirty = todayNumber(), true
	end
	Profile.save(player)
	profiles[player] = nil
end

local function change(player: Player, profile)
	profile.dirty = true
	publish(player, profile)
end

-- 대전이나 모험을 시작했으니 이제 처음 온 사람이 아닙니다
function Profile.meet(player: Player)
	local profile = profiles[player]
	if profile and (profile.newbie or not profile.data.met) then
		profile.newbie, profile.data.met = false, true
		change(player, profile)
	end
end

function Profile.addGold(player: Player, amount: number)
	local profile = profiles[player]
	if profile and amount > 0 then
		profile.data.gold += amount
		change(player, profile)
	end
end

function Profile.buyStarter(player: Player): (boolean, string?)
	local profile = profiles[player]
	if not profile then
		return false, "잠시 후 다시 시도해 주세요"
	elseif profile.data.starter then
		return false, "스타터 팩은 이미 받았어요"
	end
	local pack = Items.StarterPack
	if pack.Pass > 0 then
		MarketplaceService:PromptGamePassPurchase(player, pack.Pass)
		return false, nil
	elseif RunService:IsStudio() then
		grantStarter(profile)
		change(player, profile)
		return true, "스타터 팩 지급! (형광봉 + 정지 방패 + 150보석 + 1,000골드)"
	end
	return false, "아직 판매 준비 중이에요"
end

function Profile.buy(player: Player, id: any): (boolean, string?)
	if id == Items.StarterPack.Id then
		return Profile.buyStarter(player)
	end
	local profile = profiles[player]
	local item = type(id) == "string" and Items.ById[id]
	if not profile or not item then
		return false, "잠시 후 다시 시도해 주세요"
	elseif owns(profile, item) then
		return false, "이미 가지고 있어요"
	elseif item.QuestReward then
		return false, "솔로 모험 1장을 끝내면 무료로 얻어요!"
	end
	if item.Pass then
		if item.Pass > 0 then
			MarketplaceService:PromptGamePassPurchase(player, item.Pass)
			return false, nil
		elseif RunService:IsStudio() then
			profile.passes[item.Id] = true
			if profile.trialItem == item.Id then
				profile.trialItem = nil
			end
			wear(profile, item)
			change(player, profile)
			return true, "상품 ID가 아직 없어요. 스튜디오라 시험용으로 드렸어요"
		end
		return false, "아직 판매 준비 중이에요"
	end
	if item.Gems then
		local price = Items.price(item, todayNumber())
		if profile.data.gems < price then
			return false, "보석이 " .. (price - profile.data.gems) .. "개 모자라요"
		end
		profile.data.gems -= price
		grantOwned(profile, item.Id)
		if profile.trialItem == item.Id then
			profile.trialItem = nil
		end
		wear(profile, item)
		change(player, profile)
		return true, item.Name .. " 구매 완료!"
	end
	if not item.Gold or profile.data.gold < item.Gold then
		return false, "골드가 " .. ((item.Gold or 0) - profile.data.gold) .. " 모자라요"
	end
	profile.data.gold -= item.Gold
	grantOwned(profile, item.Id)
	wear(profile, item)
	change(player, profile)
	return true, item.Name .. " 구매 완료!"
end

-- 화면에 특가로 나온 물건을 삽니다. 그사이 날이 바뀌었으면 제값을 받지 않고 알려 줍니다
function Profile.buyDeal(player: Player, id: any): (boolean, string?)
	local item = type(id) == "string" and Items.ById[id]
	if not item or not table.find(Items.deals(todayNumber()), item) then
		return false, "오늘의 특가가 새로 바뀌었어요. 다시 골라 주세요"
	end
	return Profile.buy(player, id)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	local profile = profiles[player]
	if not purchased or not profile then
		return
	end
	if Items.StarterPack.Pass > 0 and passId == Items.StarterPack.Pass and not profile.data.starter then
		-- 보석과 골드를 주는 상품이라, 거짓 신호로 받아 가지 못하게 구매 기록을 확인하고 줍니다
		for _ = 1, 8 do
			if ownsPass(player, passId) then
				if profiles[player] == profile and not profile.data.starter then
					grantStarter(profile)
					change(player, profile)
					if Profile.changed then
						Profile.changed(player)
					end
					ReplicatedStorage.Remotes.Lobby:FireClient(player, "Toast", "첫 결제 스타터 팩 구매 완료! 고마워요")
				end
				return
			end
			task.wait(2)
		end
		ReplicatedStorage.Remotes.Lobby:FireClient(player, "Toast", "구매를 확인하고 있어요. 게임에 다시 들어오면 받을 수 있어요")
		return
	end
	for _, item in Items.List do
		if item.Pass and item.Pass > 0 and item.Pass == passId then
			profile.passes[item.Id] = true
			if profile.trialItem == item.Id then
				profile.trialItem = nil
			end
			wear(profile, item)
			change(player, profile)
			if Profile.changed then
				Profile.changed(player)
			end
			ReplicatedStorage.Remotes.Lobby:FireClient(player, "Toast", item.Name .. " 구매 완료! 고마워요")
		end
	end
end)

---------------------------------------------------------------- 하루 1판 유료 스킨 무료 체험
function Profile.startTrial(player: Player, id: any, fallbackClass: string?): (boolean, string?, string?)
	local profile = profiles[player]
	if not profile then
		return false, "잠시 후 다시 시도해 주세요", nil
	end
	local targetId = if type(id) == "string" and Items.ById[id] then id else Items.TrialDefaults[fallbackClass or "Warrior"]
	local item = Items.ById[targetId]
	if not item or item.Slot ~= "Weapon" then
		return false, "무기 스킨만 체험할 수 있어요", nil
	end
	if profile.trialWorn then
		return false, "체험 중에는 바꿀 수 없어요. 이번 판이 끝나면 다시 골라 주세요", nil
	end
	if profile.trialItem == item.Id then
		profile.trialItem = nil
		publish(player, profile)
		if Profile.changed then
			Profile.changed(player)
		end
		return true, "무료 체험 선택을 해제했어요", item.Class
	end
	if owns(profile, item) then
		wear(profile, item)
		change(player, profile)
		return true, "이미 보유한 스킨이라 바로 장착했어요!", item.Class
	end
	if profile.data.trialDay >= todayNumber() and not dailyLeft(profile, item.Id) then
		ReplicatedStorage.Remotes.Lobby:FireClient(player, "TrialOffer", item.Id)
		return false, "오늘의 1판 무료 체험은 이미 썼어요! 상점에서 영구 소장해 보세요", nil
	end
	profile.trialItem = item.Id
	publish(player, profile)
	if Profile.changed then
		Profile.changed(player)
	end
	return true, "🎁 [" .. item.Name .. "] 1판 무료 체험 적용! 이번 판 동안 직접 써 볼 수 있어요", item.Class
end

-- 한 판이 끝났을 때 체험 스킨을 실제로 들고 싸웠으면 체험권을 소모하고 구매 제안을 띄웁니다
function Profile.endTrial(player: Player, fought: boolean)
	local profile = profiles[player]
	if not profile then
		return
	end
	local used = profile.trialWorn
	profile.trialWorn = false
	if not profile.trialItem or not used or not fought then
		return
	end
	local usedId = profile.trialItem
	profile.trialItem = nil
	local item = Items.ById[usedId]
	if item and not owns(profile, item) then
		spendTrial(profile, item.Id)
		change(player, profile)
		if Profile.changed then
			Profile.changed(player)
		end
		task.delay(0.6, function()
			if player.Parent == Players then
				ReplicatedStorage.Remotes.Lobby:FireClient(player, "TrialOffer", usedId)
			end
		end)
	else
		publish(player, profile)
	end
end

---------------------------------------------------------------- 뽑기 (30회 전설 확정 천장 포함)
function Profile.draw(player: Player, kind: any): (string?, { any }?)
	local profile = profiles[player]
	if not profile then
		return "잠시 후 다시 시도해 주세요", nil
	end
	local data = profile.data
	local count = 1
	if kind == "Free" then
		local today = todayNumber()
		if data.drawDay >= today then
			return "오늘 무료 뽑기는 이미 했어요", nil
		end
		data.drawDay = today
	elseif kind == "Gold" then
		-- 스타터 팩으로 산 골드도 돈을 낸 뽑기가 되므로 같은 제한을 지킵니다
		if profile.limited and data.starter then
			return "이 계정에서는 골드 뽑기를 할 수 없어요", nil
		end
		if data.gold < Config.Draw.Gold then
			return "골드가 " .. (Config.Draw.Gold - data.gold) .. " 모자라요", nil
		end
		data.gold -= Config.Draw.Gold
	elseif kind == "Gems" or kind == "Gems10" then
		if profile.limited then
			return "이 계정에서는 보석 뽑기를 할 수 없어요", nil
		end
		local price = (Config.Draw :: any)[kind]
		if data.gems < price then
			return "보석이 " .. (price - data.gems) .. "개 모자라요", nil
		end
		data.gems -= price
		count = if kind == "Gems10" then 10 else 1
	else
		return nil, nil
	end
	local results = {}
	for i = 1, count do
		data.pity = (data.pity or 0) + 1
		local guaranteed = data.pity >= Config.Draw.Pity
		local item = Items.roll(rng, guaranteed)
		if item.Draw == "Legendary" then
			data.pity = 0
		end
		if owns(profile, item) then
			local back = Items.Rarities[item.Draw].Back
			data.gold += back
			results[i] = { id = item.Id, back = back, pity = guaranteed }
		else
			grantOwned(profile, item.Id)
			results[i] = { id = item.Id, pity = guaranteed }
		end
	end
	change(player, profile)
	return nil, results
end

---------------------------------------------------------------- 돌림판 (하루 한 번 무료, 그다음은 이용권)
function Profile.spin(player: Player): (string?, any)
	local profile = profiles[player]
	if not profile then
		return "잠시 후 다시 시도해 주세요", nil
	end
	local data = profile.data
	if data.spinDay < todayNumber() then
		data.spinDay = todayNumber()
	elseif data.spins > 0 then
		data.spins -= 1
	else
		return "오늘 무료 돌리기는 이미 했어요", nil
	end
	local index = Items.spin(rng)
	local prize: any = Items.Wheel[index]
	local result: any = { index = index }
	data.gold += prize.Gold or 0
	data.gems += prize.Gems or 0
	local item = if prize.Item then Items.ById[prize.Item] elseif prize.Draw then Items.rollRarity(rng, prize.Draw) else nil
	if item then
		result.id = item.Id
		if not owns(profile, item) then
			grantOwned(profile, item.Id)
			if profile.trialItem == item.Id and not profile.trialWorn then
				profile.trialItem = nil
			end
		elseif prize.Back then
			result.gems = prize.Back
			data.gems += prize.Back
		else
			result.gold = Items.Rarities[prize.Draw].Back
			data.gold += result.gold
		end
	end
	change(player, profile)
	return nil, result
end

-- 개발자 상품(보석 묶음, 돌림판 이용권)을 주고 알릴 말을 돌려줍니다
local function givePack(profile, pack): string
	if pack.Spins then
		profile.data.spins += pack.Spins
		return "돌림판 이용권 " .. pack.Spins .. "장을 받았어요! 고마워요"
	end
	profile.data.gems += pack.Gems
	return "보석 " .. pack.Gems .. "개를 받았어요! 고마워요"
end

function Profile.buyGems(player: Player, id: any): string?
	local profile = profiles[player]
	for _, pack in Items.Products do
		if profile and pack.Id == id then
			if pack.Spins and profile.limited then
				return "이 계정에서는 돌림판 이용권을 살 수 없어요"
			elseif pack.Product > 0 then
				MarketplaceService:PromptProductPurchase(player, pack.Product)
				return nil
			elseif RunService:IsStudio() then
				givePack(profile, pack)
				change(player, profile)
				return "상품 ID가 아직 없어요. 스튜디오라 시험용으로 드렸어요"
			end
			return "아직 판매 준비 중이에요"
		end
	end
	return nil
end

MarketplaceService.ProcessReceipt = function(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local profile = player and profiles[player]
	local pack = nil
	for _, other in Items.Products do
		if other.Product > 0 and other.Product == receipt.ProductId then
			pack = other
		end
	end
	if not player or not profile or not profile.canSave or not pack then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local receipts = profile.data.receipts
	if not table.find(receipts, receipt.PurchaseId) then
		table.insert(receipts, receipt.PurchaseId)
		if #receipts > 100 then
			table.remove(receipts, 1)
		end
		local words = givePack(profile, pack)
		change(player, profile)
		ReplicatedStorage.Remotes.Lobby:FireClient(player, "Toast", words)
	end
	profile.dirty = true
	return if Profile.save(player) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

function Profile.equip(player: Player, id: any): (boolean, string?)
	local profile = profiles[player]
	local item = type(id) == "string" and Items.ById[id]
	if not profile or not item or not owns(profile, item) then
		return false, "가지고 있지 않아요"
	end
	local slotKey = Items.key(item)
	if profile.data.equipped[slotKey] == item.Id and item.Slot ~= "Weapon" then
		profile.data.equipped[slotKey] = nil
		change(player, profile)
		return true, item.Name .. " 해제"
	end
	if item.Slot == "Weapon" and not profile.trialWorn and profile.trialItem and Items.ById[profile.trialItem] and Items.ById[profile.trialItem].Class == item.Class then
		profile.trialItem = nil
	end
	wear(profile, item)
	change(player, profile)
	return true, item.Name .. " 장착!"
end

function Profile.undress(player: Player)
	local profile = profiles[player]
	if profile then
		for _, slot in Items.Slots do
			if slot ~= "Weapon" then
				profile.data.equipped[slot] = nil
			end
		end
		change(player, profile)
	end
end

function Profile.gift(player: Player): (boolean, string)
	local profile = profiles[player]
	local today = todayNumber()
	if not profile then
		return false, "잠시 후 다시 시도해 주세요"
	elseif profile.data.giftDay >= today then
		return false, "오늘 선물은 이미 받았어요"
	end
	profile.data.giftDay = today
	profile.data.gold += Config.Economy.DailyGift
	change(player, profile)
	return true, "무료 선물 " .. Config.Economy.DailyGift .. "골드를 받았어요!"
end

---------------------------------------------------------------- 솔로 모험 이야기와 성장
-- 직업의 모험 기록: step(할 차례인 퀘스트), active(맡았는지), have(목표별 개수), exp. 저장소를 못 읽었으면 nil
function Profile.story(player: Player, class: string)
	local profile = profiles[player]
	return if profile then profile.data.adventure.classes[class] else nil
end

-- 위에서 얻은 기록을 고친 뒤 부릅니다
function Profile.storyChanged(player: Player)
	local profile = profiles[player]
	if profile then
		change(player, profile)
	end
end

-- 대결과 연습에서 쓸 모험 기술. 저장된 기록을 읽기만 합니다. 하루 한 번 체험은 모험에서만 쓰여서 넣지 않습니다
function Profile.skills(player: Player, class: string): (boolean, boolean)
	local stats = Profile.story(player, class)
	if not stats then
		return false, false
	end
	return AdventureConfig.skills(class, stats)
end

function Profile.adventureInfo(player: Player, class: string)
	local profile = profiles[player]
	if not profile then
		return { level = 1, move = false, awake = false }
	end
	local stats = profile.data.adventure.classes[class]
	local move, awake = AdventureConfig.skills(class, stats)
	local trial = profile.awakeTrial == true
	if trial and not (move and awake) then
		profile.awakeWorn = true
	end
	return { level = AdventureConfig.levelOf(stats.exp), move = move or trial, awake = awake or trial }
end

-- 이야기 퀘스트 하나를 끝냅니다. 보상을 주고 다음 퀘스트로 넘어갑니다. 첫 퀘스트였으면 선물로 준 보석 수를 돌려줍니다
function Profile.finishQuest(player: Player, class: string, quest): number?
	local profile = profiles[player]
	if not profile then
		return nil
	end
	local stats = profile.data.adventure.classes[class]
	stats.step += 1
	stats.active, stats.have = false, {}
	profile.data.gold += quest.Gold
	if quest.Final then
		grantOwned(profile, "Aura_Master")
	end
	local gift = nil
	if not profile.data.firstQuest then
		profile.data.firstQuest = true
		gift = Config.Economy.FirstQuestGems
		profile.data.gems += gift
	end
	change(player, profile)
	return gift
end

function Profile.toggleAwakeTrial(player: Player): (boolean, string)
	local profile = profiles[player]
	if not profile then
		return false, "잠시 후 다시 시도해 주세요"
	end
	if profile.awakeWorn then
		return false, "체험 중에는 끌 수 없어요. 대기실로 나가면 자동으로 꺼져요"
	end
	if profile.awakeTrial then
		profile.awakeTrial = false
		publish(player, profile)
		return true, "체험을 껐어요"
	end
	if profile.data.awakeTrialDay >= todayNumber() then
		return false, "오늘 체험은 이미 썼어요"
	end
	profile.awakeTrial = true
	publish(player, profile)
	return true, "🔥 다음에 출발하는 모험 한 번 동안 전직 기술 두 개를 모두 쓸 수 있어요!"
end

function Profile.consumeAwakeTrial(player: Player)
	local profile = profiles[player]
	if profile and profile.awakeWorn then
		profile.awakeTrial, profile.awakeWorn = false, false
		profile.data.awakeTrialDay = todayNumber()
		change(player, profile)
	end
end

function Profile.buyInstantAwake(player: Player, class: any): (boolean, string)
	local profile = profiles[player]
	if not profile or type(class) ~= "string" or not AdventureConfig.Classes[class] then
		return false, "잠시 후 다시 시도해 주세요"
	end
	local stats = profile.data.adventure.classes[class]
	local move, awake = AdventureConfig.skills(class, stats)
	if move and awake then
		return false, "이미 모든 모험 스킬이 열려 있어요"
	end
	local cost = AdventureConfig.InstantAwakeGems
	if profile.data.gems < cost then
		return false, "보석이 " .. (cost - profile.data.gems) .. "개 모자라요"
	end
	profile.data.gems -= cost
	stats.boughtAwake = true
	change(player, profile)
	return true, Config.Classes[class].Name .. "의 모험 기술 두 개를 모두 배웠어요! 다음 모험이나 대결부터 쓸 수 있어요"
end

function Profile.spendRevive(player: Player, useGems: boolean): (boolean, string?)
	local profile = profiles[player]
	if not profile then
		return false, "잠시 후 다시 시도해 주세요"
	end
	if useGems then
		if profile.data.gems < AdventureConfig.ReviveGems then
			return false, "보석이 부족해요"
		end
		profile.data.gems -= AdventureConfig.ReviveGems
	else
		if profile.data.gold < AdventureConfig.ReviveGold then
			return false, "골드가 부족해요"
		end
		profile.data.gold -= AdventureConfig.ReviveGold
	end
	change(player, profile)
	return true, nil
end

if RunService:IsStudio() then
	local missing = if Items.StarterPack.Pass == 0 then 1 else 0
	for _, item in Items.List do
		missing += if item.Pass == 0 then 1 else 0
	end
	for _, pack in Items.Products do
		missing += if pack.Product == 0 then 1 else 0
	end
	if missing > 0 then
		print("상품 ID가 없는 로벅스 물건: " .. missing .. "개 (연결 방법은 README.md)")
	end
end

function Profile.look(player: Player, class: string)
	local profile = profiles[player]
	local current = Items.look(if profile then worn(profile) else {}, class)
	if profile and profile.trialItem then
		local trial = Items.ById[profile.trialItem]
		if trial and trial.Slot == "Weapon" and trial.Class == class and not owns(profile, trial) then
			current.Weapon = trial.Id
			if player:GetAttribute("MatchId") then
				profile.trialWorn = true
			end
		end
	end
	return current
end

task.spawn(function()
	while true do
		task.wait(120)
		for player in table.clone(profiles) do
			Profile.save(player)
		end
	end
end)

game:BindToClose(function()
	local left = 0
	for player in table.clone(profiles) do
		left += 1
		task.spawn(function()
			Profile.save(player)
			left -= 1
		end)
	end
	local deadline = os.clock() + 20
	while left > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)

return Profile
