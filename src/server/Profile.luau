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
	-- 깬 챕터 번호를 하나씩 기억합니다. 3장을 먼저 깨도 1, 2장의 첫 정복 보너스가 남습니다
	local cleared = {}
	local saved = if type(adv.cleared) == "table" then adv.cleared else {}
	for id in saved do
		cleared[tostring(id)] = true
	end
	for id = 1, tonumber(adv.maxChapter) or 0 do
		cleared[tostring(id)] = true
	end
	adv.cleared, adv.maxChapter = cleared, nil
	adv.classes = if type(adv.classes) == "table" then adv.classes else {}
	for _, class in Config.Order do
		local c = if type(adv.classes[class]) == "table" then adv.classes[class] else {}
		adv.classes[class] = {
			kills = tonumber(c.kills) or 0,
			special = tonumber(c.special) or 0,
			bosses = tonumber(c.bosses) or 0,
			boughtAwake = c.boughtAwake == true,
		}
	end
	return adv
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
	player:SetAttribute("TrialItem", profile.trialItem)
	player:SetAttribute("AwakeTrialDay", profile.data.awakeTrialDay)
	player:SetAttribute("AwakeTrialOn", profile.awakeTrial == true)
	player:SetAttribute("Pity", profile.data.pity)
	player:SetAttribute("StarterOwned", profile.data.starter == true)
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

-- 게임패스는 저장소가 아니라 로블록스 구매 기록으로 확인합니다
local function checkPasses(player: Player, profile)
	local found = false
	for _, item in Items.List do
		if item.Pass and item.Pass > 0 then
			local ok, has = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, item.Pass)
			end)
			if ok and has then
				profile.passes[item.Id] = true
				found = true
			end
		end
	end
	if Items.StarterPack.Pass > 0 and not profile.data.starter then
		local ok, has = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, Items.StarterPack.Pass)
		end)
		if ok and has then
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
		awakeTrialDay = 0,
		pity = 0,
		starter = false,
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
					data.awakeTrialDay = tonumber(saved.awakeTrialDay) or 0
					data.pity = tonumber(saved.pity) or 0
					data.starter = saved.starter == true
					data.gems = tonumber(saved.gems) or 0
					data.saveSeq = tonumber(saved.saveSeq) or 0
					data.receipts = if type(saved.receipts) == "table" then saved.receipts else {}
					data.owned = if type(saved.owned) == "table" then saved.owned else {}
					data.equipped = if type(saved.equipped) == "table" then saved.equipped else {}
					data.adventure = ensureAdventure(saved.adventure)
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
	if profile and profile.trialWorn then
		profile.data.trialDay, profile.dirty = todayNumber(), true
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
		return false, "솔로 모험 직업 퀘스트를 모두 깨면 무료로 얻어요!"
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
		if profile.data.gems < item.Gems then
			return false, "보석이 " .. (item.Gems - profile.data.gems) .. "개 모자라요"
		end
		profile.data.gems -= item.Gems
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

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	local profile = profiles[player]
	if not purchased or not profile then
		return
	end
	if Items.StarterPack.Pass > 0 and passId == Items.StarterPack.Pass and not profile.data.starter then
		grantStarter(profile)
		change(player, profile)
		if Profile.changed then
			Profile.changed(player)
		end
		ReplicatedStorage.Remotes.Lobby:FireClient(player, "Toast", "첫 결제 스타터 팩 구매 완료! 고마워요")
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
	if profile.data.trialDay >= todayNumber() then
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
		profile.data.trialDay = todayNumber()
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

function Profile.buyGems(player: Player, id: any): string?
	local profile = profiles[player]
	for _, pack in Items.Packs do
		if profile and pack.Id == id then
			if pack.Product > 0 then
				MarketplaceService:PromptProductPurchase(player, pack.Product)
				return nil
			elseif RunService:IsStudio() then
				profile.data.gems += pack.Gems
				change(player, profile)
				return "상품 ID가 아직 없어요. 시험용 보석 " .. pack.Gems .. "개를 드렸어요"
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
	for _, other in Items.Packs do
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
		profile.data.gems += pack.Gems
		change(player, profile)
		ReplicatedStorage.Remotes.Lobby:FireClient(player, "Toast", "보석 " .. pack.Gems .. "개를 받았어요! 고마워요")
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

---------------------------------------------------------------- 솔로 모험 성장 & 퀘스트
function Profile.adventureInfo(player: Player, class: string)
	local profile = profiles[player]
	local cfg = AdventureConfig.Classes[class]
	if not profile or not cfg then
		return { level = 1, move = false, awake = false }
	end
	local stats = profile.data.adventure.classes[class]
	local q1 = stats.boughtAwake or stats[cfg.Quests[1].Stat] >= cfg.Quests[1].Need
	local q2 = stats.boughtAwake or stats[cfg.Quests[2].Stat] >= cfg.Quests[2].Need
	local trial = profile.awakeTrial == true
	if trial and not (q1 and q2) then
		profile.awakeWorn = true
	end
	return {
		level = AdventureConfig.levelOf(stats.kills),
		move = q1 or trial,
		awake = q2 or trial,
	}
end

function Profile.recordAdventure(player: Player, class: string, statName: string, add: number)
	local profile = profiles[player]
	local cfg = AdventureConfig.Classes[class]
	if not profile or not cfg or add <= 0 then
		return
	end
	local stats = profile.data.adventure.classes[class]
	local before = {}
	for i, q in cfg.Quests do
		before[i] = stats[q.Stat] >= q.Need
	end
	stats[statName] = (stats[statName] or 0) + add
	for i, q in cfg.Quests do
		if not before[i] and stats[q.Stat] >= q.Need then
			if i == 3 then
				grantOwned(profile, "Aura_Master")
			end
			ReplicatedStorage.Remotes.Lobby:FireClient(player, "Toast", "🎉 퀘스트 완료! " .. q.Reward)
		end
	end
	change(player, profile)
end

function Profile.clearChapter(player: Player, chapterId: number): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end
	local adv = profile.data.adventure
	local id = tostring(chapterId)
	local first = not adv.cleared[id]
	adv.cleared[id] = true
	change(player, profile)
	return first
end

function Profile.toggleAwakeTrial(player: Player): (boolean, string)
	local profile = profiles[player]
	if not profile then
		return false, "잠시 후 다시 시도해 주세요"
	end
	if profile.awakeWorn then
		return false, "체험 중에는 끌 수 없어요. 이번 모험이 끝나면 자동으로 꺼져요"
	end
	if profile.awakeTrial then
		profile.awakeTrial = false
		publish(player, profile)
		return true, "모험 각성 체험 선택을 해제했어요"
	end
	if profile.data.awakeTrialDay >= todayNumber() then
		return false, "오늘의 모험 풀각성 무료 체험(1회)은 이미 사용했어요!"
	end
	profile.awakeTrial = true
	publish(player, profile)
	return true, "🔥 다음에 출발하는 모험 1판 동안 전용 이동기(F)와 각성 스킬이 모두 열립니다!"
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
	local quests = AdventureConfig.Classes[class].Quests
	if stats.boughtAwake or (stats[quests[1].Stat] >= quests[1].Need and stats[quests[2].Stat] >= quests[2].Need) then
		return false, "이미 모든 모험 스킬이 열려 있어요"
	end
	local cost = AdventureConfig.InstantAwakeGems
	if profile.data.gems < cost then
		return false, "보석이 " .. (cost - profile.data.gems) .. "개 모자라요"
	end
	profile.data.gems -= cost
	stats.boughtAwake = true
	change(player, profile)
	return true, Config.Classes[class].Name .. " 모험 전용 이동기(F) + 각성 스킬 즉시 해금 완료!"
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
	for _, pack in Items.Packs do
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
