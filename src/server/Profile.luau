-- 골드, 산 물건, 게임패스 확인. 화면에는 플레이어 속성(Attribute)으로 전달합니다
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)

local Profile = {}
local rng = Random.new()
local profiles: { [Player]: any } = {}
Profile.changed = nil :: ((player: Player) -> ())? -- 장착이 바뀌었을 때

-- 게시하지 않은 게임에서는 저장소를 쓸 수 없어 이번 접속 동안만 유지됩니다
local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("ClassArena_v1")
end)

local function key(player: Player): string
	return "player_" .. player.UserId
end

local function owns(profile, item): boolean
	return item.Gold == 0 or profile.passes[item.Id] == true or table.find(profile.data.owned, item.Id) ~= nil
end

-- 가지고 있는 것만 골라낸 장착 상태
local function worn(profile): { [string]: string }
	local result = {}
	for key, id in profile.data.equipped do
		local item = Items.ById[id]
		if item and Items.key(item) == key and owns(profile, item) then
			result[key] = id
		end
	end
	return result
end

local function publish(player: Player, profile)
	local list = table.clone(profile.data.owned)
	for id in profile.passes do
		table.insert(list, id)
	end
	player:SetAttribute("Gold", profile.data.gold)
	player:SetAttribute("Gems", profile.data.gems)
	player:SetAttribute("GiftDay", profile.data.giftDay)
	player:SetAttribute("DrawDay", profile.data.drawDay)
	player:SetAttribute("Owned", HttpService:JSONEncode(list))
	player:SetAttribute("Worn", HttpService:JSONEncode(worn(profile)))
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
	if found and profiles[player] == profile then
		publish(player, profile)
		if Profile.changed then
			Profile.changed(player)
		end
	end
end

-- 유료 뽑기를 할 수 없는 나라나 계정인지 확인합니다. 확인하지 못하면 막아 둡니다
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
	local data = { gold = Config.Economy.StartGold, giftDay = 0, drawDay = 0, gems = 0, owned = {}, equipped = {}, receipts = {} }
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
					data.gems = tonumber(saved.gems) or 0
					data.receipts = if type(saved.receipts) == "table" then saved.receipts else {}
					data.owned = if type(saved.owned) == "table" then saved.owned else {}
					data.equipped = if type(saved.equipped) == "table" then saved.equipped else {}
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
	local profile = { data = data, passes = {}, canSave = canSave, dirty = false, limited = true }
	profiles[player] = profile
	player:SetAttribute("SaveOn", canSave)
	publish(player, profile)
	task.spawn(checkPasses, player, profile)
	task.spawn(checkPolicy, player, profile)
end

function Profile.save(player: Player): boolean
	local profile = profiles[player]
	-- 불러오기에 실패했으면 기존 기록을 덮어쓰지 않도록 저장하지 않습니다
	if not profile or not profile.canSave or not profile.dirty or not store then
		return false
	end
	profile.dirty = false
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync(key(player), profile.data)
	end)
	if not ok then
		profile.dirty = true
		warn("저장 실패:", player.Name, err)
	end
	return ok
end

function Profile.release(player: Player)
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

local function wear(profile, item)
	profile.data.equipped[Items.key(item)] = item.Id
end

function Profile.buy(player: Player, id: any): (boolean, string?)
	local profile = profiles[player]
	local item = type(id) == "string" and Items.ById[id]
	if not profile or not item then
		return false, "잠시 후 다시 시도해 주세요"
	elseif owns(profile, item) then
		return false, "이미 가지고 있어요"
	end
	if item.Pass then
		if item.Pass > 0 then
			MarketplaceService:PromptGamePassPurchase(player, item.Pass)
			return false, nil -- 결과는 구매 창이 닫힌 뒤에 처리
		elseif RunService:IsStudio() then
			profile.passes[item.Id] = true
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
		table.insert(profile.data.owned, item.Id)
		wear(profile, item)
		change(player, profile)
		return true, item.Name .. " 구매 완료!"
	end
	if profile.data.gold < item.Gold then
		return false, "골드가 " .. (item.Gold - profile.data.gold) .. " 모자라요"
	end
	profile.data.gold -= item.Gold
	table.insert(profile.data.owned, item.Id)
	wear(profile, item)
	change(player, profile)
	return true, item.Name .. " 구매 완료!"
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	local profile = profiles[player]
	if not purchased or not profile then
		return
	end
	for _, item in Items.List do
		if item.Pass and item.Pass > 0 and item.Pass == passId then
			profile.passes[item.Id] = true
			wear(profile, item)
			change(player, profile)
			if Profile.changed then
				Profile.changed(player)
			end
			ReplicatedStorage.Remotes.Lobby:FireClient(player, "Toast", item.Name .. " 구매 완료! 고마워요")
		end
	end
end)

-- 뽑기. 성공하면 나온 것들의 목록을 돌려줍니다
function Profile.draw(player: Player, kind: any): (string?, { any }?)
	local profile = profiles[player]
	if not profile then
		return "잠시 후 다시 시도해 주세요", nil
	end
	local data = profile.data
	local count = 1
	if kind == "Free" then
		local today = os.time() // 86400
		if data.drawDay >= today then
			return "오늘 무료 뽑기는 이미 했어요", nil
		end
		data.drawDay = today
	elseif kind == "Gold" then
		if data.gold < Config.Draw.Gold then
			return "골드가 " .. (Config.Draw.Gold - data.gold) .. " 모자라요", nil
		end
		data.gold -= Config.Draw.Gold
	elseif kind == "Gems" or kind == "Gems10" then
		-- 보석은 로벅스로 사는 것이라 유료 뽑기 규칙을 따릅니다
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
		local item = Items.roll(rng)
		if owns(profile, item) then
			local back = Items.Rarities[item.Draw].Back
			data.gold += back
			results[i] = { id = item.Id, back = back }
		else
			table.insert(data.owned, item.Id)
			results[i] = { id = item.Id }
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
				return nil -- 보석은 아래 ProcessReceipt에서 지급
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

-- 보석 구매 처리. 저장까지 끝나야 완료로 답하고, 같은 영수증은 한 번만 지급합니다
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

-- 이미 장착한 것을 다시 누르면 벗습니다 (무기는 항상 하나를 듭니다)
function Profile.equip(player: Player, id: any): (boolean, string?)
	local profile = profiles[player]
	local item = type(id) == "string" and Items.ById[id]
	if not profile or not item or not owns(profile, item) then
		return false, "가지고 있지 않아요"
	end
	local key = Items.key(item)
	if profile.data.equipped[key] == item.Id and item.Slot ~= "Weapon" then
		profile.data.equipped[key] = nil
		change(player, profile)
		return true, item.Name .. " 해제"
	end
	wear(profile, item)
	change(player, profile)
	return true, item.Name .. " 장착!"
end

-- 무기만 남기고 모두 벗습니다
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
	local today = os.time() // 86400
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

-- 스튜디오에서 아직 로벅스와 연결하지 않은 물건이 몇 개인지 출력 창에 알려 줍니다
if RunService:IsStudio() then
	local missing = 0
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
	return Items.look(if profile then worn(profile) else {}, class)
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
